(* Protocol round 62: adversarial negative probes over the
   rollout item wire (history/src/rollout_payload.rs
   RolloutItemWire, history/src/lib.rs CompactedItem /
   RolloutLine, protocol.rs DynamicToolsUpdated payload /
   InterAgentCommunication / TokenUsageRecord / WorldStateItem,
   security_risk.rs, retained_context.rs, realtime.rs),
   continuing rounds 48-61. Primary occurrence census is
   complete and event_msg arms closed in round 61; this round
   moves to the rollout envelope above them. Each probe is a
   wire that necessarily violates an upstream serde constraint
   and asserts interception on the main path
   (Codex_rollout.rollout_item_of_json / decode_rollout_line,
   reached from rollout replay) or the gate sub-path, never a
   fail-open default: a known tag without its payload must not
   degrade to the forward-compat unknown item, dynamic-tool /
   inter-agent / compacted / world-state / token-usage
   identity and payload fields must not be fabricated or
   silently dropped, raw security / retained / realtime
   payloads must carry their typed shape, and duplicate known
   fields must not let the first spelling win. Controls pin
   the upstream defaults that do exist (compacted Option
   fields absent-or-null, the legacy numeric window_id,
   token-usage model default, security optional fields,
   response-item metadata absent-or-null, line ordinal
   absent-or-null, unknown extra fields ignored, no
   deny_unknown_fields) so strictness does not overshoot.
   Registered divergences, not probed: a truly unknown future
   tag stays Item_unknown in the rollout reader (established
   forward-compat tolerance; the strict typed layer in
   Codex_rollout_typed_payloads rejects it), session_meta /
   turn_context payload interiors keep their established
   minimal-fixture leniency (only the envelope object shape
   is probed), thread ids are UUIDs upstream but the occx
   wire carries plain strings, and the line images envelope
   stays raw-preserved. ococ overlap registered only;
   nothing reused. *)

module J = Codex_json
module Rollout = Codex_rollout

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* rollout_item_of_json arm, rollout replay *)
  | Gate_connected_round62

let wiring_registry =
  [
    ("rollout_item_of_json", Reached_inside_protocol);
    ("decode_rollout_line", Reached_inside_protocol);
    ("compacted_item_of_json", Reached_inside_protocol);
    ("dynamic_tools_updated payload", Reached_inside_protocol);
    ("inter_agent_communication_of_json_result", Reached_inside_protocol);
    ("token_usage_record_of_json_result", Reached_inside_protocol);
    ("world_state_item_of_json_result", Reached_inside_protocol);
    ("dynamic_tool_spec_of_json_result", Reached_inside_protocol);
    ("security_risk_score payload", Reached_inside_protocol);
    ("retained_context payload", Reached_inside_protocol);
    ("realtime_item_of_json", Reached_inside_protocol);
    ("rollout_item_gate", Gate_connected_round62);
  ]

(* Gate sub-path: a rollout item off the wire is only honoured
   when it parses strictly. *)
let rollout_item_gate json = Rollout.rollout_item_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let item tag payload = obj [ ("type", J.String tag); ("payload", payload) ]

(* Pre-fix decoders may raise instead of returning Error
   (req_string Parse_error); a raise is a probe failure, not
   a selfcheck crash, so it maps to a sentinel Ok. *)
let safe_gate json =
  try rollout_item_gate json with _ -> Ok (Rollout.Item_unknown J.Null)

let gate tag payload = safe_gate (item tag payload)

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields

let known_tags =
  [
    "session_meta"; "dynamic_tools_updated"; "response_item";
    "inter_agent_communication"; "inter_agent_communication_metadata";
    "compacted"; "turn_context"; "token_usage_record"; "world_state";
    "security_risk_score"; "retained_context"; "event_msg"; "realtime_item";
  ]

let dynamic_tool =
  obj
    [
      ("type", J.String "function");
      ("name", J.String "lookup");
      ("description", J.String "look up");
      ("inputSchema", obj [ ("type", J.String "object") ]);
    ]

let dynamic_fields =
  [ ("thread_id", J.String "thread-1"); ("tools", J.Array [ dynamic_tool ]) ]

let inter_agent_fields =
  [
    ("author", J.String "/root");
    ("recipient", J.String "/root/worker");
    ("other_recipients", J.Array []);
    ("content", J.String "do it");
    ("trigger_turn", J.Bool true);
  ]

let usage_fields =
  [
    ("input_tokens", J.Number "10");
    ("cached_input_tokens", J.Number "2");
    ("output_tokens", J.Number "3");
    ("reasoning_output_tokens", J.Number "1");
    ("total_tokens", J.Number "13");
  ]

let token_record_fields =
  [
    ("thread_id", J.String "thread-1");
    ("turn_id", J.String "turn-1");
    ("session_id", J.String "thread-1");
    ("root_turn_id", J.String "turn-1");
    ("response_id", J.String "resp-1");
    ("model", J.String "gpt-5");
    ("usage", obj usage_fields);
    ("turn_token_usage", obj usage_fields);
    ("thread_token_usage", obj usage_fields);
  ]

let compacted_fields =
  [
    ("message", J.String "summary");
    ("window_number", J.Number "1");
    ("compaction_response_id", J.String "resp-1");
  ]

let world_fields =
  [ ("full", J.Bool true); ("state", obj [ ("cwd", J.String "/work") ]) ]

let security_fields =
  [
    ("scores", obj [ ("risk", J.Number "0.5") ]);
    ("call_id", J.String "call-1");
    ("sampled_at", J.String "2026-12-26T00:00:00Z");
  ]

let retained_payload =
  obj
    [
      ("type", J.String "accepted_file_audio");
      ( "evidence",
        obj
          [
            ("turn_id", J.String "turn-1");
            ("model", J.String "gpt-5");
            ("provider", J.String "openai");
            ("file_ids", J.Array [ J.String "file-1" ]);
          ] );
    ]

let realtime_payload =
  obj
    [
      ("id", J.String "rt-1");
      ("realtime_session_id", J.String "sess-1");
      ("type", J.String "realtime_session_started");
    ]

let response_payload =
  obj
    [
      ("type", J.String "message");
      ("role", J.String "user");
      ( "content",
        J.Array
          [ obj [ ("type", J.String "input_text"); ("text", J.String "hi") ] ]
      );
    ]

let failed_turn_payload rejected =
  obj
    [
      ("type", J.String "task_complete");
      ("turn_id", J.String "turn-1");
      ("last_agent_message", J.Null);
      ( "error",
        obj
          [
            ("message", J.String "Invalid recording");
            ("codex_error_info", J.String "bad_request");
            ("rejected_audio_file_ids", rejected);
          ] );
    ]

let safe_line json =
  try Rollout.decode_rollout_line json
  with _ ->
    Ok
      {
        Rollout.timestamp = "";
        ordinal = None;
        images = None;
        item = Rollout.Item_unknown J.Null;
      }

let line fields =
  safe_line
    (obj (("timestamp", J.String "2026-12-26T00:00:00.000Z") :: fields))

let checks =
  [
    ( "known rollout tag without payload is not unknown item",
      List.for_all
        (fun tag -> is_error (safe_gate (obj [ ("type", J.String tag) ])))
        known_tags );
    ( "known rollout tag with non-object payload is strict",
      List.for_all
        (fun tag -> is_error (gate tag (J.String "payload")))
        known_tags
      && is_error (gate "compacted" J.Null)
      && is_error (gate "world_state" (J.Array []))
      && is_error (gate "session_meta" (J.Number "1"))
      && is_error (gate "turn_context" J.Null) );
    ( "rollout tag itself is required string",
      is_error (safe_gate (obj [ ("payload", obj []) ]))
      && is_error
           (rollout_item_gate
              (obj [ ("type", J.Number "1"); ("payload", obj []) ]))
      && is_error (safe_gate (J.Array []))
      && is_error (rollout_item_gate J.Null) );
    ( "duplicate envelope fields do not let first spelling win",
      is_error
        (rollout_item_gate
           (obj
              [
                ("type", J.String "world_state");
                ("type", J.String "compacted");
                ("payload", obj world_fields);
              ]))
      && is_error
           (rollout_item_gate
              (obj
                 [
                   ("type", J.String "world_state");
                   ("payload", obj world_fields);
                   ("payload", obj []);
                 ]))
      && is_error
           (rollout_item_gate
              (obj
                 [
                   ("type", J.String "response_item");
                   ("payload", response_payload);
                   ("metadata", obj []);
                   ("metadata", obj []);
                 ])) );
    ( "dynamic tools identity and catalog are not fabricated",
      is_error (gate "dynamic_tools_updated" (obj (without dynamic_fields "thread_id")))
      && is_error (gate "dynamic_tools_updated" (obj (without dynamic_fields "tools")))
      && is_error
           (gate "dynamic_tools_updated"
              (obj (set_field dynamic_fields "thread_id" (J.Number "1"))))
      && is_error
           (gate "dynamic_tools_updated"
              (obj (set_field dynamic_fields "tools" (J.String "lookup"))))
      && is_error
           (gate "dynamic_tools_updated"
              (obj (dynamic_fields @ [ ("tools", J.Array []) ]))) );
    ( "dynamic tool specs are not dropped or fabricated",
      is_error
        (gate "dynamic_tools_updated"
           (obj
              (set_field dynamic_fields "tools"
                 (J.Array [ obj [ ("type", J.String "function") ] ]))))
      && is_error
           (gate "dynamic_tools_updated"
              (obj
                 (set_field dynamic_fields "tools"
                    (J.Array [ obj [ ("type", J.String "functoin") ] ]))))
      && is_error
           (gate "dynamic_tools_updated"
              (obj
                 (set_field dynamic_fields "tools"
                    (J.Array
                       [
                         obj
                           [
                             ("type", J.String "function");
                             ("name", J.Number "1");
                             ("description", J.String "look up");
                             ("inputSchema", obj []);
                           ];
                       ]))))
      && is_error
           (gate "dynamic_tools_updated"
              (obj
                 (set_field dynamic_fields "tools"
                    (J.Array
                       [
                         obj
                           [
                             ("type", J.String "function");
                             ("name", J.String "lookup");
                             ("description", J.String "look up");
                             ("input_schema", obj []);
                           ];
                       ])))) );
    ( "dynamic namespace specs are strict",
      is_error
        (gate "dynamic_tools_updated"
           (obj
              (set_field dynamic_fields "tools"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "namespace");
                          ("name", J.String "tools");
                          ("description", J.String "group");
                        ];
                    ]))))
      && is_error
           (gate "dynamic_tools_updated"
              (obj
                 (set_field dynamic_fields "tools"
                    (J.Array
                       [
                         obj
                           [
                             ("type", J.String "namespace");
                             ("name", J.String "tools");
                             ("description", J.String "group");
                             ( "tools",
                               J.Array
                                 [ obj [ ("type", J.String "function") ] ] );
                           ];
                       ]))))
      && is_ok
           (gate "dynamic_tools_updated"
              (obj
                 (set_field dynamic_fields "tools"
                    (J.Array
                       [
                         obj
                           [
                             ("type", J.String "namespace");
                             ("name", J.String "tools");
                             ("description", J.String "group");
                             ("tools", J.Array [ dynamic_tool ]);
                           ];
                       ])))) );
    ( "inter agent metadata trigger is not defaulted false",
      is_error (gate "inter_agent_communication_metadata" (obj []))
      && is_error
           (gate "inter_agent_communication_metadata"
              (obj [ ("trigger_turn", J.String "true") ]))
      && is_error
           (gate "inter_agent_communication_metadata"
              (obj
                 [ ("trigger_turn", J.Bool true); ("trigger_turn", J.Bool false) ]))
      && is_ok
           (gate "inter_agent_communication_metadata"
              (obj [ ("trigger_turn", J.Bool false) ])) );
    ( "inter agent identity and content are not fabricated",
      is_error
        (gate "inter_agent_communication"
           (obj (without inter_agent_fields "author")))
      && is_error
           (gate "inter_agent_communication"
              (obj (without inter_agent_fields "recipient")))
      && is_error
           (gate "inter_agent_communication"
              (obj (without inter_agent_fields "content")))
      && is_error
           (gate "inter_agent_communication"
              (obj (without inter_agent_fields "trigger_turn")))
      && is_error
           (gate "inter_agent_communication"
              (obj (set_field inter_agent_fields "content" (J.Number "1"))))
      && is_error
           (gate "inter_agent_communication"
              (obj (set_field inter_agent_fields "trigger_turn" J.Null))) );
    ( "inter agent paths and option fields are strict",
      is_error
        (gate "inter_agent_communication"
           (obj (set_field inter_agent_fields "author" (J.String "worker"))))
      && is_error
           (gate "inter_agent_communication"
              (obj
                 (set_field inter_agent_fields "recipient"
                    (J.String "/root/Worker"))))
      && is_error
           (gate "inter_agent_communication"
              (obj
                 (set_field inter_agent_fields "other_recipients"
                    (J.Array [ J.Number "1" ]))))
      && is_error
           (gate "inter_agent_communication"
              (obj (inter_agent_fields @ [ ("id", J.Number "1") ])))
      && is_error
           (gate "inter_agent_communication"
              (obj (inter_agent_fields @ [ ("encrypted_content", J.Bool true) ])))
      && is_error
           (gate "inter_agent_communication"
              (obj
                 (inter_agent_fields
                 @ [ ("internal_chat_message_metadata_passthrough", J.String "x") ])))
      && is_error
           (gate "inter_agent_communication"
              (obj (inter_agent_fields @ [ ("author", J.String "/root") ]))) );
    ( "compacted message is not fabricated empty",
      is_error (gate "compacted" (obj (without compacted_fields "message")))
      && is_error
           (gate "compacted"
              (obj (set_field compacted_fields "message" (J.Number "1"))))
      && is_error
           (gate "compacted"
              (obj (set_field compacted_fields "message" J.Null)))
      && is_error
           (gate "compacted"
              (obj (compacted_fields @ [ ("message", J.String "other") ]))) );
    ( "compacted replacement history is not cleared or dropped",
      is_error
        (gate "compacted"
           (obj
              (compacted_fields
              @ [ ("replacement_history", J.String "history") ])))
      && is_error
           (gate "compacted"
              (obj
                 (compacted_fields
                 @ [
                     ( "replacement_history",
                       J.Array
                         [
                           obj
                             [
                               ("type", J.String "message");
                               ("id", obj [ ("id", J.String "msg-1") ]);
                               ("role", J.String "user");
                               ("content", J.Array []);
                             ];
                         ] );
                   ])))
      && is_error
           (gate "compacted"
              (obj
                 (compacted_fields
                 @ [ ("replacement_history_metadata", J.String "meta") ])))
      && is_error
           (gate "compacted"
              (obj
                 (compacted_fields
                 @ [
                     ("replacement_history", J.Array [ response_payload ]);
                     ("replacement_history_metadata", J.Array [ J.String "meta" ]);
                   ]))) );
    ( "compacted window number is a strict u64 option",
      is_error
        (gate "compacted"
           (obj (set_field compacted_fields "window_number" (J.String "1"))))
      && is_error
           (gate "compacted"
              (obj (set_field compacted_fields "window_number" (J.Number "-1"))))
      && is_error
           (gate "compacted"
              (obj (set_field compacted_fields "window_number" (J.Number "1.5"))))
      && is_ok
           (gate "compacted"
              (obj (set_field compacted_fields "window_number" J.Null))) );
    ( "compacted window ids are not cleared on wrong type",
      is_error
        (gate "compacted"
           (obj (compacted_fields @ [ ("first_window_id", J.Bool true) ])))
      && is_error
           (gate "compacted"
              (obj (compacted_fields @ [ ("previous_window_id", J.Array []) ])))
      && is_error
           (gate "compacted"
              (obj (compacted_fields @ [ ("window_id", J.Bool true) ])))
      && is_error
           (gate "compacted"
              (obj (compacted_fields @ [ ("window_id", J.Number "-1") ]))) );
    ( "compacted response id and token record are not cleared",
      is_error
        (gate "compacted"
           (obj
              (set_field compacted_fields "compaction_response_id"
                 (J.Number "1"))))
      && is_error
           (gate "compacted"
              (obj
                 (compacted_fields
                 @ [ ("latest_token_usage_record", J.String "record") ])))
      && is_error
           (gate "compacted"
              (obj
                 (compacted_fields
                 @ [ ("latest_token_usage_record", obj []) ])))
      && is_ok
           (gate "compacted"
              (obj
                 (compacted_fields
                 @ [ ("latest_token_usage_record", obj token_record_fields) ]))) );
    ( "compacted checkpoint payloads are not raw-accepted",
      is_error
        (gate "compacted"
           (obj (compacted_fields @ [ ("guardian_history", J.String "x") ])))
      && is_error
           (gate "compacted"
              (obj (compacted_fields @ [ ("retained_context", J.Array []) ])))
      && is_error
           (gate "compacted"
              (obj (compacted_fields @ [ ("mcp_resource_origins", J.Number "1") ])))
      && is_error
           (gate "compacted"
              (obj (compacted_fields @ [ ("resume_metadata", J.Bool true) ]))) );
    ( "world state full and state are not defaulted",
      is_error (gate "world_state" (obj (without world_fields "full")))
      && is_error (gate "world_state" (obj (without world_fields "state")))
      && is_error
           (gate "world_state"
              (obj (set_field world_fields "full" (J.String "true"))))
      && is_error
           (gate "world_state"
              (obj (set_field world_fields "state" (J.Array []))))
      && is_error
           (gate "world_state" (obj (world_fields @ [ ("full", J.Bool false) ]))) );
    ( "token usage record identity is not fabricated",
      is_error
        (gate "token_usage_record"
           (obj (without token_record_fields "thread_id")))
      && is_error
           (gate "token_usage_record"
              (obj (without token_record_fields "response_id")))
      && is_error
           (gate "token_usage_record"
              (obj (set_field token_record_fields "turn_id" (J.Number "1"))))
      && is_error
           (gate "token_usage_record"
              (obj (set_field token_record_fields "model" (J.Bool true))))
      && is_error
           (gate "token_usage_record"
              (obj (token_record_fields @ [ ("model", J.String "other") ]))) );
    ( "token usage record usage trio is not zeroed",
      is_error
        (gate "token_usage_record" (obj (without token_record_fields "usage")))
      && is_error
           (gate "token_usage_record"
              (obj (without token_record_fields "turn_token_usage")))
      && is_error
           (gate "token_usage_record"
              (obj (without token_record_fields "thread_token_usage")))
      && is_error
           (gate "token_usage_record"
              (obj
                 (set_field token_record_fields "usage"
                    (obj (without usage_fields "total_tokens")))))
      && is_error
           (gate "token_usage_record"
              (obj (set_field token_record_fields "usage" (J.String "usage")))) );
    ( "security risk scores are a required number map",
      is_error (gate "security_risk_score" (obj (without security_fields "scores")))
      && is_error
           (gate "security_risk_score"
              (obj (set_field security_fields "scores" (J.Array []))))
      && is_error
           (gate "security_risk_score"
              (obj
                 (set_field security_fields "scores"
                    (obj [ ("risk", J.String "high") ]))))
      && is_error
           (gate "security_risk_score"
              (obj (security_fields @ [ ("scores", obj []) ]))) );
    ( "security risk option fields are strict",
      is_error
        (gate "security_risk_score"
           (obj (set_field security_fields "call_id" (J.Number "1"))))
      && is_error
           (gate "security_risk_score"
              (obj (set_field security_fields "sampled_at" (J.Number "1"))))
      && is_error
           (gate "security_risk_score"
              (obj (set_field security_fields "sampled_at" (J.String "yesterday"))))
      && is_ok
           (gate "security_risk_score"
              (obj [ ("scores", obj []); ("action", J.String "anything") ])) );
    ( "retained context event tag and evidence are strict",
      is_error (gate "retained_context" (obj []))
      && is_error
           (gate "retained_context"
              (obj [ ("type", J.String "accepted_file_audi") ]))
      && is_error
           (gate "retained_context"
              (obj [ ("type", J.String "accepted_file_audio") ]))
      && is_error
           (gate "retained_context"
              (obj
                 [
                   ("type", J.String "accepted_file_audio");
                   ("evidence", J.String "evidence");
                 ]))
      && is_error
           (gate "retained_context"
              (obj
                 [
                   ("type", J.String "accepted_file_audio");
                   ( "evidence",
                     obj
                       [
                         ("turn_id", J.String "turn-1");
                         ("model", J.String "gpt-5");
                         ("provider", J.String "openai");
                         ("file_ids", J.Array [ J.Number "1" ]);
                       ] );
                 ]))
      && is_ok (gate "retained_context" retained_payload) );
    ( "realtime item identity and content are strict on rollout",
      is_error
        (gate "realtime_item"
           (obj
              [
                ("realtime_session_id", J.String "sess-1");
                ("type", J.String "realtime_session_started");
              ]))
      && is_error
           (gate "realtime_item"
              (obj
                 [
                   ("id", J.String "rt-1");
                   ("realtime_session_id", J.String "sess-1");
                   ("type", J.String "realtime_session_starte");
                 ]))
      && is_error
           (gate "realtime_item"
              (obj
                 [
                   ("id", J.String "rt-1");
                   ("realtime_session_id", J.String "sess-1");
                   ("observed_at_ms", J.String "1000");
                   ("type", J.String "realtime_session_started");
                 ]))
      && is_ok (gate "realtime_item" realtime_payload) );
    ( "response item metadata is a strict object option",
      is_error
        (rollout_item_gate
           (obj
              [
                ("type", J.String "response_item");
                ("payload", response_payload);
                ("metadata", J.String "meta");
              ]))
      && is_error
           (rollout_item_gate
              (obj
                 [
                   ("type", J.String "response_item");
                   ("payload", response_payload);
                   ("metadata", J.Array []);
                 ]))
      && is_ok
           (rollout_item_gate
              (obj
                 [
                   ("type", J.String "response_item");
                   ("payload", response_payload);
                   ("metadata", J.Null);
                 ]))
      && is_ok
           (rollout_item_gate
              (obj
                 [
                   ("type", J.String "response_item");
                   ("payload", response_payload);
                   ("metadata", obj []);
                 ])) );
    ( "event rejected audio ids are a strict string vec",
      is_error
        (gate "event_msg"
           (failed_turn_payload (J.Array [ J.String "file-1"; J.Number "2" ])))
      && is_error (gate "event_msg" (failed_turn_payload (J.String "file-1")))
      && is_ok (gate "event_msg" (failed_turn_payload (J.Array [ J.String "file-1" ]))) );
    ( "rollout line envelope duplicates are strict",
      is_error
        (safe_line
           (obj
              [
                ("timestamp", J.String "2026-12-26T00:00:00.000Z");
                ("timestamp", J.String "2026-12-26T00:00:01.000Z");
                ("type", J.String "world_state");
                ("payload", obj world_fields);
              ]))
      && is_error
           (line
              [
                ("ordinal", J.Number "1");
                ("ordinal", J.Number "2");
                ("type", J.String "world_state");
                ("payload", obj world_fields);
              ])
      && is_error
           (line
              [
                ("ordinal", J.Number "-1");
                ("type", J.String "world_state");
                ("payload", obj world_fields);
              ])
      && is_error
           (line
              [
                ("ordinal", J.Number "1.5");
                ("type", J.String "world_state");
                ("payload", obj world_fields);
              ]) );
    ( "rollout upstream defaults control",
      is_ok (gate "compacted" (obj [ ("message", J.String "summary") ]))
      && is_ok
           (gate "compacted"
              (obj
                 [
                   ("message", J.String "summary");
                   ("window_id", J.Number "7");
                   ("compaction_response_id", J.Null);
                   ("latest_token_usage_record", J.Null);
                   ("guardian_history", J.Null);
                 ]))
      && is_ok
           (gate "dynamic_tools_updated"
              (obj [ ("thread_id", J.String "thread-1"); ("tools", J.Array []) ]))
      && is_ok
           (gate "token_usage_record"
              (obj (without token_record_fields "model")))
      && is_ok
           (line
              [
                ("ordinal", J.Null);
                ("type", J.String "world_state");
                ("payload", obj world_fields);
              ])
      && is_ok
           (gate "inter_agent_communication"
              (obj (without inter_agent_fields "other_recipients"))) );
    ( "rollout unknown tag and extra fields control",
      (match
         rollout_item_gate
           (obj
              [
                ("type", J.String "future_item");
                ("payload", obj [ ("x", J.Number "1") ]);
              ])
       with
       | Ok (Rollout.Item_unknown _) -> true
       | _ -> false)
      && is_ok
           (rollout_item_gate
              (obj
                 [
                   ("type", J.String "world_state");
                   ("payload", obj world_fields);
                   ("future_field", J.Bool true);
                 ]))
      && is_ok
           (gate "world_state" (obj (world_fields @ [ ("future_field", J.Number "1") ]))) );
    ( "rollout gate subpath triggers strict path",
      is_error (gate "compacted" (obj []))
      && is_ok (gate "compacted" (obj compacted_fields))
      && is_ok (gate "dynamic_tools_updated" (obj dynamic_fields))
      && is_ok (gate "inter_agent_communication" (obj inter_agent_fields))
      && is_ok (gate "token_usage_record" (obj token_record_fields))
      && is_ok (gate "world_state" (obj world_fields))
      && is_ok (gate "security_risk_score" (obj security_fields))
      && List.length wiring_registry = 12 );
  ]

let check_count = List.length checks
