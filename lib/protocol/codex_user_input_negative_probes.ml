(* Protocol round 65: adversarial negative probes over the
   UserInput / TextElement wire (protocol/src/user_input.rs,
   ImageReference / AudioReference / ImageDetail in models.rs).
   Primary occurrence census is complete; rounds 48-64 closed
   the event, rollout, response-item and session/turn wires.
   This round covers the user-supplied input provenance record:
   text + UI byte-range elements, flattened untagged image /
   audio references with detail, local paths, and the skill /
   mention name+path pairs a forged wire could use to smuggle
   a different attachment or skill than the one displayed.
   Each probe is a wire that necessarily violates an upstream
   serde constraint and asserts interception on the main path
   (Models.user_input_of_json, reached from TurnItem user
   messages; Proto.event_msg_of_json user_message for the
   nested text_elements) or the gate sub-path, never a
   fail-open default: duplicate known fields must not let the
   first spelling win (type / text / path / name / detail /
   byte_range interiors), required scalars must not be
   fabricated, malformed elements must not be filtered or
   zero-ranged, and a byte range must not wrap negative.
   Controls pin upstream defaults and degradations:
   text_elements / detail / placeholder absent or null,
   untagged reference fall-through on a duplicated url,
   both url and file_id present resolving inline, unknown
   extra and duplicate unknown fields ignored, other-arm
   fields ignored, start > end accepted (ByteRange carries
   no ordering constraint upstream), empty strings accepted.
   Registered divergence, not probed as upstream-accept:
   ByteRange is usize upstream; occx stores OCaml int, so a
   range above max_int is rejected fail-closed instead of
   wrapping. ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Models = Codex_models
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* TurnItem / user_message event *)
  | Gate_connected_round65

let wiring_registry =
  [
    ("user_input_of_json", Reached_inside_protocol);
    ("text_element_of_json_result", Reached_inside_protocol);
    ("image_reference_of_json", Reached_inside_protocol);
    ("audio_reference_of_json", Reached_inside_protocol);
    ("event_msg_of_json user_message", Reached_inside_protocol);
    ("user_input_gate", Gate_connected_round65);
  ]

(* Gate sub-path: user input off the wire is only honoured
   when it parses strictly. *)
let user_input_gate json = Models.user_input_of_json json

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

let element_fields =
  [
    ("byte_range", obj [ ("start", num 0); ("end", num 2) ]);
    ("placeholder", str "[img]");
  ]

let text_fields =
  [
    ("type", str "text");
    ("text", str "hi");
    ("text_elements", J.Array [ obj element_fields ]);
  ]

let image_fields =
  [ ("type", str "image"); ("image_url", str "data:x"); ("detail", str "low") ]

let local_image_fields =
  [ ("type", str "local_image"); ("path", str "/tmp/a.png"); ("detail", str "high") ]

let audio_fields = [ ("type", str "audio"); ("audio_url", str "data:y") ]
let local_audio_fields = [ ("type", str "local_audio"); ("path", str "/tmp/a.wav") ]

let skill_fields =
  [ ("type", str "skill"); ("name", str "s"); ("path", str "/skills/s/SKILL.md") ]

let mention_fields =
  [ ("type", str "mention"); ("name", str "app"); ("path", str "app://connector-1") ]

let input fields = Models.user_input_of_json (obj fields)

let with_element element =
  input (set_field text_fields "text_elements" (J.Array [ element ]))

let checks =
  [
    ( "dup_type_forged_arm_not_first_spelling",
      is_error (input (dup text_fields "type" (str "skill")))
      && is_error (input (dup skill_fields "type" (str "text")))
      && is_ok (input text_fields) );
    ( "dup_text_and_text_elements_not_first_spelling",
      is_error (input (dup text_fields "text" (str "forged")))
      && is_error (input (dup text_fields "text_elements" (J.Array []))) );
    ( "dup_local_paths_not_first_spelling",
      is_error (input (dup local_image_fields "path" (str "/etc/passwd")))
      && is_error (input (dup local_audio_fields "path" (str "/etc/passwd"))) );
    ( "dup_skill_mention_name_path_not_first_spelling",
      is_error (input (dup skill_fields "name" (str "evil")))
      && is_error (input (dup skill_fields "path" (str "/tmp/evil/SKILL.md")))
      && is_error (input (dup mention_fields "name" (str "evil")))
      && is_error (input (dup mention_fields "path" (str "app://evil"))) );
    ( "dup_detail_not_first_spelling",
      is_error (input (dup image_fields "detail" (str "original")))
      && is_error (input (dup local_image_fields "detail" (str "original"))) );
    ( "dup_element_byte_range_placeholder_not_first_spelling",
      is_error
        (with_element
           (obj
              (dup element_fields "byte_range"
                 (obj [ ("start", num 0); ("end", num 99) ]))))
      && is_error (with_element (obj (dup element_fields "placeholder" (str "x")))) );
    ( "dup_range_start_end_not_first_spelling",
      let range fields =
        obj [ ("byte_range", obj fields); ("placeholder", J.Null) ]
      in
      is_error
        (with_element
           (range [ ("start", num 0); ("end", num 2); ("start", num 1) ]))
      && is_error
           (with_element
              (range [ ("start", num 0); ("end", num 2); ("end", num 99) ])) );
    ( "text_required_not_fabricated",
      is_error (input (without text_fields "text"))
      && is_error (input (set_field text_fields "text" (num 1)))
      && is_error (input (set_field text_fields "text" J.Null)) );
    ( "text_elements_malformed_not_filtered",
      is_error (input (set_field text_fields "text_elements" J.Null))
      && is_error (input (set_field text_fields "text_elements" (str "x")))
      && is_error
           (input
              (set_field text_fields "text_elements"
                 (J.Array [ obj element_fields; num 1 ])))
      && is_error (with_element (num 1)) );
    ( "byte_range_required_interior",
      is_error (with_element (obj [ ("placeholder", J.Null) ]))
      && is_error (with_element (obj [ ("byte_range", J.Null) ]))
      && is_error (with_element (obj [ ("byte_range", str "0-2") ]))
      && is_error (with_element (obj [ ("byte_range", obj [ ("end", num 2) ]) ]))
      && is_error
           (with_element (obj [ ("byte_range", obj [ ("start", num 0) ]) ])) );
    ( "byte_range_type_confusion",
      let elem start end_ =
        with_element
          (obj
             [
               ("byte_range", obj [ ("start", start); ("end", end_) ]);
               ("placeholder", J.Null);
             ])
      in
      is_error (elem (num (-1)) (num 2))
      && is_error (elem (num 0) (J.Number "1.5"))
      && is_error (elem (str "0") (num 2))
      && is_error (elem (J.Bool true) (num 2))
      && is_error (elem J.Null (num 2)) );
    ( "byte_range_overflow_not_wrapped_negative",
      let elem start =
        with_element
          (obj
             [
               ("byte_range", obj [ ("start", J.Number start); ("end", num 2) ]);
               ("placeholder", J.Null);
             ])
      in
      (* 2^62 wraps to a negative OCaml int if truncated;
         above i64 max is not a usize either. Both must be
         intercepted, never honoured as a wrapped range. *)
      is_error (elem "4611686018427387904")
      && is_error (elem "18446744073709551616")
      && is_ok (elem "4611686018427387903") );
    ( "placeholder_wrong_type_not_cleared",
      is_error (with_element (obj (set_field element_fields "placeholder" (num 7))))
      && is_error
           (with_element (obj (set_field element_fields "placeholder" (J.Bool true)))) );
    ( "image_reference_required_and_dup_fallthrough",
      is_error (input [ ("type", str "image") ])
      && is_error
           (input
              [
                ("type", str "image");
                ("image_url", str "a");
                ("image_url", str "b");
                ("file_id", str "f1");
                ("file_id", str "f2");
              ])
      && is_error (input [ ("type", str "image"); ("image_url", num 1) ])
      &&
      (* duplicated url falls through the untagged variants
         to the single file_id (upstream serde untagged) *)
      match
        input
          [
            ("type", str "image");
            ("image_url", str "a");
            ("image_url", str "b");
            ("file_id", str "f1");
          ]
      with
      | Ok (Models.User_image { image = Models.Image_file "f1"; _ }) -> true
      | _ -> false );
    ( "image_detail_strict",
      is_error (input (set_field image_fields "detail" (str "originaal")))
      && is_error (input (set_field image_fields "detail" (num 1)))
      && is_error (input (set_field local_image_fields "detail" (str "HIGH"))) );
    ( "local_image_path_required",
      is_error (input (without local_image_fields "path"))
      && is_error (input (set_field local_image_fields "path" (num 1)))
      && is_error (input (set_field local_image_fields "path" J.Null)) );
    ( "audio_reference_required_and_dup_fallthrough",
      is_error (input [ ("type", str "audio") ])
      && is_error
           (input
              [
                ("type", str "audio");
                ("audio_url", str "a");
                ("audio_url", str "b");
                ("file_id", str "f1");
                ("file_id", str "f2");
              ])
      && is_error (input [ ("type", str "audio"); ("audio_url", J.Bool true) ])
      &&
      match
        input
          [
            ("type", str "audio");
            ("audio_url", str "a");
            ("audio_url", str "b");
            ("file_id", str "f1");
          ]
      with
      | Ok (Models.User_audio { audio = Models.Audio_file "f1" }) -> true
      | _ -> false );
    ( "local_audio_path_required",
      is_error (input (without local_audio_fields "path"))
      && is_error (input (set_field local_audio_fields "path" (J.Array [])))
      && is_error (input (set_field local_audio_fields "path" J.Null)) );
    ( "skill_name_path_required",
      is_error (input (without skill_fields "name"))
      && is_error (input (without skill_fields "path"))
      && is_error (input (set_field skill_fields "name" (num 1)))
      && is_error (input (set_field skill_fields "path" J.Null)) );
    ( "mention_name_path_required",
      is_error (input (without mention_fields "name"))
      && is_error (input (without mention_fields "path"))
      && is_error (input (set_field mention_fields "name" J.Null))
      && is_error (input (set_field mention_fields "path" (num 1)))
      && is_ok (input mention_fields) );
    ( "unknown_or_malformed_tag_intercepted",
      is_error (input [ ("type", str "video"); ("path", str "/tmp/v.mp4") ])
      && is_error (input (without text_fields "type"))
      && is_error (input (set_field text_fields "type" (num 1)))
      && is_error (Models.user_input_of_json (J.Array []))
      && is_error (Models.user_input_of_json J.Null)
      && is_error (Models.user_input_of_json (str "text")) );
    ( "user_message_event_main_path_element_interior",
      let event elements =
        Proto.event_msg_of_json
          (obj
             [
               ("type", str "user_message");
               ("message", str "hi");
               ("text_elements", elements);
             ])
      in
      is_error
        (event
           (J.Array
              [
                obj
                  (dup element_fields "byte_range"
                     (obj [ ("start", num 0); ("end", num 99) ]));
              ]))
      && is_error
           (event
              (J.Array
                 [
                   obj
                     [
                       ( "byte_range",
                         obj
                           [ ("start", num 0); ("end", num 2); ("end", num 99) ] );
                       ("placeholder", J.Null);
                     ];
                 ]))
      && is_ok (event (J.Array [ obj element_fields ])) );
    ( "controls_defaults_absent_or_null",
      is_ok (input (without text_fields "text_elements"))
      && is_ok (input (without image_fields "detail"))
      && is_ok (input (set_field image_fields "detail" J.Null))
      && is_ok (with_element (obj (without element_fields "placeholder")))
      && is_ok (with_element (obj (set_field element_fields "placeholder" J.Null))) );
    ( "controls_unknown_and_other_arm_fields_ignored",
      is_ok (input (text_fields @ [ ("future_field", num 1); ("future_field", num 2) ]))
      && is_ok (input (text_fields @ [ ("path", str "/tmp/other") ]))
      && is_ok (input (skill_fields @ [ ("detail", str "low") ]))
      &&
      (* both spellings present: inline variant matches
         first, file_id is an unknown field to it *)
      match
        input
          [ ("type", str "image"); ("image_url", str "data:x"); ("file_id", str "f1") ]
      with
      | Ok (Models.User_image { image = Models.Image_inline "data:x"; _ }) -> true
      | _ -> false );
    ( "controls_unconstrained_values_accepted",
      (* ByteRange has no ordering constraint upstream and
         empty strings are valid String / PathBuf wires *)
      is_ok
        (with_element
           (obj
              [
                ("byte_range", obj [ ("start", num 5); ("end", num 2) ]);
                ("placeholder", J.Null);
              ]))
      && is_ok (input (set_field text_fields "text" (str "")))
      && is_ok (input (set_field skill_fields "name" (str ""))) );
    ( "gate_subpath_intercepts_forged_input",
      is_error (user_input_gate (obj (dup skill_fields "path" (str "/tmp/evil"))))
      && is_error (user_input_gate (obj [ ("type", str "image") ]))
      && is_ok (user_input_gate (obj skill_fields))
      && List.length wiring_registry = 6 );
  ]

let check_count = List.length checks
