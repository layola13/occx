(* Protocol round 56: adversarial negative probes over the
   message / reasoning / delta / plan event wire
   (agent_message / user_message / agent_reasoning /
   agent_reasoning_raw_content /
   agent_reasoning_section_break /
   agent_message_content_delta / plan_delta /
   reasoning_content_delta / reasoning_raw_content_delta /
   plan_update), continuing rounds 48-55. Primary
   occurrence census is complete; each probe is a wire
   that necessarily violates an upstream serde constraint
   (protocol.rs AgentMessageEvent, UserMessageEvent,
   AgentReasoningEvent, AgentReasoningRawContentEvent,
   AgentReasoningSectionBreakEvent,
   AgentMessageContentDeltaEvent, PlanDeltaEvent,
   ReasoningContentDeltaEvent,
   ReasoningRawContentDeltaEvent,
   TargetedAnswerModeration; items.rs AgentMessageDelivery,
   AsyncUserInputQuestion, MessageFileEnvironment and the
   fail-closed StoredModeration; memory_citation.rs
   MemoryCitation; models.rs MessagePhase, ImageDetail,
   AudioReference; user_input.rs TextElement; plan_tool.rs
   UpdatePlanArgs / PlanItemArg) and asserts interception
   on the main path (event_msg_of_json, reached from
   rollout replay) or the gate sub-path, never a fail-open
   default: a missing message / text / delta must not be
   fabricated empty, a phase / delivery / detail / order /
   step-status near-miss must not clear or degrade, a
   malformed question / citation / audio reference / text
   element must not be dropped or zeroed, an unknown field
   in a deny_unknown_fields payload must not pass.
   Controls pin the upstream defaults that do exist
   (Option fields missing-as-None, serde(default) lists and
   indices, section-break defaults, moderation display /
   wellbeing values fail-closed rather than rejected,
   delta content_format serde(skip), unknown extra fields
   ignored where upstream has no deny_unknown_fields) so
   strictness does not overshoot. Registered divergence,
   not probed: MessagePhase skill / mention struct
   variants are valid upstream but the occx phase type
   carries only the three unit variants, so an object
   phase is not asserted either way here.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round56

let wiring_registry =
  [
    ("agent_message_event_of_json_result", Reached_inside_protocol);
    ("user_message_event_of_json_result", Reached_inside_protocol);
    ("agent_reasoning_event_of_json_result", Reached_inside_protocol);
    ( "agent_reasoning_raw_content_event_of_json_result",
      Reached_inside_protocol );
    ( "agent_reasoning_section_break_event_of_json_result",
      Reached_inside_protocol );
    ( "agent_message_content_delta_event_of_json_result",
      Reached_inside_protocol );
    ("plan_delta_event_of_json_result", Reached_inside_protocol);
    ("reasoning_content_delta_event_of_json_result", Reached_inside_protocol);
    ( "reasoning_raw_content_delta_event_of_json_result",
      Reached_inside_protocol );
    ("plan_update_event_of_json_result", Reached_inside_protocol);
    ("message_event_gate", Gate_connected_round56);
  ]

(* Gate sub-path: a message event off the wire is only
   honoured when it parses strictly end to end. *)
let message_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let replace_field fields key value =
  obj (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)

let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = message_event_gate (event tag fields)
let strings xs = J.Array (List.map (fun s -> J.String s) xs)

let question_fields =
  [ ("title", J.String "pick one"); ("options", strings [ "a"; "b" ]) ]

let citation_entry_fields =
  [
    ("path", J.String "MEMORY.md");
    ("lineStart", J.Number "1");
    ("lineEnd", J.Number "2");
    ("note", J.String "relevant");
  ]

let agent_fields =
  [
    ( "moderation",
      obj [ ("item_id", J.String "item-1"); ("moderated", J.Bool false) ] );
    ("message", J.String "hello");
    ("phase", J.String "final_answer");
    ( "memory_citation",
      obj
        [
          ("entries", J.Array [ obj citation_entry_fields ]);
          ("rolloutIds", strings [ "rollout-1" ]);
        ] );
    ("delivery", J.String "async");
    ("questions", J.Array [ obj question_fields ]);
    ( "file_environment",
      obj
        [
          ("environmentId", J.String "env-1");
          ("cwd", J.String "/work");
          ("workspaceRoots", strings [ "/work" ]);
        ] );
  ]

let text_element_fields =
  [
    ( "byte_range",
      obj [ ("start", J.Number "0"); ("end", J.Number "3") ] );
    ("placeholder", J.Null);
  ]

let user_fields =
  [
    ("client_id", J.String "client-1");
    ("message", J.String "hi there");
    ("images", strings [ "data:image/png;base64,AA" ]);
    ("image_details", J.Array [ J.String "high"; J.Null ]);
    ("file_ids", strings [ "file-1" ]);
    ("file_id_details", J.Array [ J.String "low" ]);
    ("image_order", strings [ "inline"; "file" ]);
    ("local_images", strings [ "/tmp/a.png" ]);
    ("local_image_details", J.Array [ J.String "auto" ]);
    ("audio", strings [ "data:audio/wav;base64,AA" ]);
    ( "audio_references",
      J.Array [ obj [ ("file_id", J.String "audio-1") ] ] );
    ("audio_order", strings [ "file" ]);
    ("local_audio", strings [ "/tmp/a.wav" ]);
    ("text_elements", J.Array [ obj text_element_fields ]);
  ]

let delta_fields =
  [
    ("thread_id", J.String "thread-1");
    ("turn_id", J.String "turn-1");
    ("item_id", J.String "item-1");
    ("delta", J.String "partial");
  ]

let plan_fields =
  [
    ("explanation", J.String "doing it");
    ( "plan",
      J.Array
        [
          obj
            [ ("step", J.String "first"); ("status", J.String "in_progress") ];
          obj [ ("step", J.String "second"); ("status", J.String "pending") ];
        ] );
  ]

let checks =
  [
    ( "agent message is not fabricated empty",
      is_error
        (message_event_gate
           (drop_field (("type", J.String "agent_message") :: agent_fields)
              "message"))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "message" (J.Number "1")))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "message" J.Null)) );
    ( "agent phase near-miss is not cleared",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "phase" (J.String "final_answerr")))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "phase" (J.Number "1"))) );
    ( "agent delivery near-miss is not cleared",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "delivery" (J.String "sync")))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "delivery" (J.Bool true))) );
    ( "agent questions malformed element is not dropped",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "questions"
              (J.Array [ obj [ ("options", J.Null) ] ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "questions" (J.String "pick one"))) );
    ( "agent question options and unknown fields strict",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "questions"
              (J.Array
                 [
                   obj
                     [
                       ("title", J.String "pick");
                       ("options", J.Array [ J.Number "1" ]);
                     ];
                 ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "questions"
                 (J.Array
                    [ obj (question_fields @ [ ("extra", J.Bool true) ]) ]))) );
    ( "agent file environment identity is not fabricated",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "file_environment"
              (obj [ ("workspaceRoots", strings [ "/work" ]) ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "file_environment"
                 (obj
                    [
                      ("environmentId", J.String "env-1");
                      ("cwd", J.Number "1");
                      ("workspaceRoots", J.Array [ J.Number "1" ]);
                    ]))) );
    ( "agent memory citation entry is not fabricated",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "memory_citation"
              (obj
                 [
                   ( "entries",
                     J.Array [ drop_field citation_entry_fields "path" ] );
                   ("rolloutIds", strings []);
                 ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "memory_citation"
                 (obj
                    [
                      ( "entries",
                        J.Array
                          [
                            replace_field citation_entry_fields "lineStart"
                              (J.Number "-1");
                          ] );
                      ("rolloutIds", strings []);
                    ]))) );
    ( "agent memory citation line range and rollouts strict",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "memory_citation"
              (obj
                 [
                   ( "entries",
                     J.Array
                       [
                         replace_field citation_entry_fields "lineEnd"
                           (J.Number "4294967296");
                       ] );
                   ("rolloutIds", strings []);
                 ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "memory_citation"
                 (obj
                    [
                      ("entries", J.Array []);
                      ("rolloutIds", J.Array [ J.Null ]);
                    ]))) );
    ( "agent moderation identity and flag strict",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "moderation" (obj [ ("moderated", J.Bool true) ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "moderation"
                 (obj
                    [
                      ("item_id", J.String "item-1");
                      ("moderated", J.String "yes");
                    ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "agent_message") :: agent_fields)
                 "moderation" (J.String "clear"))) );
    ( "user message is not fabricated empty",
      is_error
        (message_event_gate
           (drop_field (("type", J.String "user_message") :: user_fields)
              "message"))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "message" (J.Array []))) );
    ( "user client id wrong type is not cleared",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "client_id" (J.Number "1")))
      && is_ok
           (message_event_gate
              (drop_field (("type", J.String "user_message") :: user_fields)
                 "client_id")) );
    ( "user optional string lists elements not dropped",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "images" (J.Array [ J.Number "1" ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "file_ids" (J.String "file-1")))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "audio" (J.Array [ J.Null ]))) );
    ( "user image detail near-miss is not cleared",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "image_details" (strings [ "hihg" ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "file_id_details" (J.Array [ J.Number "1" ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "local_image_details" (J.String "high"))) );
    ( "user image and audio order near-miss not dropped",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "image_order" (strings [ "inlin" ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "audio_order" (J.Array [ J.Number "1" ]))) );
    ( "user local media elements are not dropped",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "local_images" (J.Array [ J.Bool true ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "local_audio" (J.String "/tmp/a.wav"))) );
    ( "user audio reference malformed is not dropped",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "audio_references" (J.Array [ obj [] ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "audio_references"
                 (J.Array [ obj [ ("audio_url", J.Number "1") ] ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "audio_references" (J.String "audio-1"))) );
    ( "user text element malformed is not zeroed",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "text_elements"
              (J.Array [ obj [ ("placeholder", J.Null) ] ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "text_elements"
                 (J.Array
                    [
                      obj
                        [
                          ( "byte_range",
                            obj
                              [
                                ("start", J.Number "-1");
                                ("end", J.Number "3");
                              ] );
                          ("placeholder", J.Null);
                        ];
                    ]))) );
    ( "user text element placeholder and list strict",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "user_message") :: user_fields)
              "text_elements"
              (J.Array
                 [ replace_field text_element_fields "placeholder" (J.Number "1") ])))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "user_message") :: user_fields)
                 "text_elements" (J.String "span"))) );
    ( "agent reasoning text is not fabricated empty",
      is_error (gate "agent_reasoning" [])
      && is_error (gate "agent_reasoning" [ ("text", J.Number "1") ])
      && is_ok (gate "agent_reasoning" [ ("text", J.String "thinking") ]) );
    ( "agent reasoning raw content text required",
      is_error (gate "agent_reasoning_raw_content" [])
      && is_error (gate "agent_reasoning_raw_content" [ ("text", J.Null) ])
      && is_ok
           (gate "agent_reasoning_raw_content" [ ("text", J.String "raw") ]) );
    ( "reasoning section break defaults strict wrong type",
      is_ok (gate "agent_reasoning_section_break" [])
      && is_error
           (gate "agent_reasoning_section_break" [ ("item_id", J.Number "1") ])
      && is_error
           (gate "agent_reasoning_section_break"
              [ ("summary_index", J.String "0") ])
      && is_error
           (gate "agent_reasoning_section_break"
              [ ("summary_index", J.Number "1.5") ]) );
    ( "agent message delta identity and delta required",
      is_error
        (message_event_gate
           (drop_field
              (("type", J.String "agent_message_content_delta") :: delta_fields)
              "delta"))
      && is_error
           (message_event_gate
              (replace_field
                 (("type", J.String "agent_message_content_delta")
                  :: delta_fields)
                 "thread_id" (J.Number "1"))) );
    ( "plan delta identity and delta required",
      is_error
        (message_event_gate
           (drop_field (("type", J.String "plan_delta") :: delta_fields)
              "item_id"))
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "plan_delta") :: delta_fields)
                 "delta" J.Null)) );
    ( "reasoning delta summary index default strict",
      is_ok (gate "reasoning_content_delta" delta_fields)
      && is_error
           (gate "reasoning_content_delta"
              (delta_fields @ [ ("summary_index", J.String "0") ]))
      && is_error
           (message_event_gate
              (drop_field
                 (("type", J.String "reasoning_content_delta") :: delta_fields)
                 "turn_id")) );
    ( "reasoning raw delta content index default strict",
      is_ok (gate "reasoning_raw_content_delta" delta_fields)
      && is_error
           (gate "reasoning_raw_content_delta"
              (delta_fields @ [ ("content_index", J.Number "1.5") ]))
      && is_error
           (message_event_gate
              (replace_field
                 (("type", J.String "reasoning_raw_content_delta")
                  :: delta_fields)
                 "delta" (J.Array []))) );
    ( "plan update plan and step status strict",
      is_error (gate "plan_update" [ ("explanation", J.Null) ])
      && is_error
           (gate "plan_update"
              [
                ( "plan",
                  J.Array
                    [
                      obj
                        [
                          ("step", J.String "first");
                          ("status", J.String "done");
                        ];
                    ] );
              ])
      && is_error
           (gate "plan_update"
              [
                ( "plan",
                  J.Array [ obj [ ("status", J.String "pending") ] ] );
              ]) );
    ( "plan update unknown fields are rejected",
      is_error (gate "plan_update" (plan_fields @ [ ("extra", J.Bool true) ]))
      && is_error
           (gate "plan_update"
              [
                ( "plan",
                  J.Array
                    [
                      obj
                        [
                          ("step", J.String "first");
                          ("status", J.String "pending");
                          ("extra", J.Bool true);
                        ];
                    ] );
              ])
      && is_error
           (message_event_gate
              (replace_field (("type", J.String "plan_update") :: plan_fields)
                 "explanation" (J.Number "1"))) );
    ( "message duplicate known field is rejected",
      is_error
        (gate "agent_message"
           [ ("message", J.String "a"); ("message", J.String "b") ])
      && is_error
           (gate "user_message"
              [ ("message", J.String "a"); ("message", J.String "b") ])
      && is_error (gate "plan_delta" (delta_fields @ [ ("delta", J.String "x") ])) );
    ( "message upstream defaults control",
      is_ok (gate "agent_message" [ ("message", J.String "hello") ])
      && is_ok (gate "user_message" [ ("message", J.String "hi") ])
      && is_ok
           (gate "user_message"
              [ ("message", J.String "hi"); ("images", J.Null) ])
      && is_ok (gate "plan_update" [ ("plan", J.Array []) ])
      && is_ok
           (gate "agent_message"
              [
                ("message", J.String "hello");
                ( "moderation",
                  obj
                    [
                      ("item_id", J.String "item-1");
                      ("moderated", J.Bool false);
                      ("display", J.String "unreadable");
                      ("promptWellbeingResults", J.Number "1");
                    ] );
              ]) );
    ( "message unknown extra and skipped fields control",
      is_ok
        (gate "agent_message"
           [ ("message", J.String "hello"); ("future_field", J.Number "1") ])
      && is_ok
           (gate "agent_message_content_delta"
              (delta_fields @ [ ("content_format", J.Number "1") ]))
      && is_ok (gate "agent_message" agent_fields)
      && is_ok (gate "user_message" user_fields)
      && is_ok (gate "plan_update" plan_fields) );
    ( "message gate subpath triggers strict path",
      is_error
        (message_event_gate
           (replace_field (("type", J.String "agent_message") :: agent_fields)
              "phase" (J.String "final_answerr")))
      && is_ok (gate "agent_message" agent_fields)
      && is_ok (gate "user_message" user_fields)
      && is_ok (gate "plan_delta" delta_fields)
      && List.length wiring_registry = 11 );
  ]

let check_count = List.length checks
