(* Protocol round 60: adversarial negative probes over the
   session / dynamic-request / raw-response / private-session
   / collab-begin / sub-agent-activity event wire
   (session_configured, dynamic_tool_call_request,
   raw_response_item, raw_response_completed,
   private_session_event, collab_agent_spawn_begin,
   collab_agent_interaction_begin, collab_close_begin,
   collab_resume_begin, sub_agent_activity), continuing
   rounds 48-59. Primary occurrence census is complete;
   each probe is a wire that necessarily violates an
   upstream serde constraint (protocol.rs
   SessionConfiguredEvent manual Deserialize Wire,
   RawResponseItemEvent, RawResponseCompletedEvent,
   GuardianResponseAttribution, CollabAgentSpawnBeginEvent,
   CollabAgentInteractionBeginEvent, CollabCloseBeginEvent,
   CollabResumeBeginEvent, SubAgentActivityEvent,
   SubAgentActivityKind, SessionNetworkProxyRuntime;
   dynamic_tools.rs DynamicToolCallRequest camelCase;
   response_usage.rs ResponseUsageMetadata; agent_path.rs
   AgentPath try_from String; models.rs ResponseItem) and
   asserts interception on the main path (event_msg_of_json,
   reached from rollout replay) or the gate sub-path, never
   a fail-open default: a malformed permission_profile /
   legacy sandbox_policy must not degrade to disabled
   (that is a privilege widening, not a cosmetic default),
   a missing profile pair must not fabricate disabled, an
   approval policy near-miss must not default to
   on-request, identity / prompt / model must not be
   fabricated empty, a snake_case call_id must not satisfy
   the camelCase callId wire, a malformed raw item must not
   degrade to Other, Option fields must not be cleared on
   a wrong type, a reasoning effort must not default to
   medium, a sub-agent kind near-miss must not default to
   started, an invalid agent_path must not be honoured,
   and a duplicate known field must not let the first
   spelling win. PrivateSessionEvent has no upstream serde
   form (in-process, serde(skip) variant); its externally
   tagged shape is the occx lossless convention, probed so
   a malformed payload cannot fabricate an interrupted
   TurnAborted. Controls pin the upstream defaults that do
   exist (thread_id falls back to session_id,
   approvals_reviewer / started_at_ms / occurred_at_ms
   serde defaults, legacy sandbox_policy projection when
   permission_profile is absent or null, thread_source
   arbitrary Feature string, Option fields missing-as-None,
   ResponseItem unknown future tag as Other, unit events
   context_compacted / shutdown_complete, unknown extra
   fields ignored, no deny_unknown_fields) so strictness
   does not overshoot. Registered divergence, not probed:
   session/thread ids are UUIDs and cwd an AbsolutePathBuf
   upstream, but the occx wire carries plain strings and
   established fixtures use non-UUID ids. ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round60

let wiring_registry =
  [
    ("session_configured_event_of_json_result", Reached_inside_protocol);
    ("dynamic_tool_call_request_of_json_result", Reached_inside_protocol);
    ("raw_response_item_event_of_json_result", Reached_inside_protocol);
    ("raw_response_completed_event_of_json_result", Reached_inside_protocol);
    ("private_session_event_of_json_result", Reached_inside_protocol);
    ("collab_agent_spawn_begin_event_of_json_result", Reached_inside_protocol);
    ( "collab_agent_interaction_begin_event_of_json_result",
      Reached_inside_protocol );
    ("collab_close_begin_event_of_json_result", Reached_inside_protocol);
    ("collab_resume_begin_event_of_json_result", Reached_inside_protocol);
    ("sub_agent_activity_event_of_json_result", Reached_inside_protocol);
    ("session_network_proxy_runtime_of_json", Reached_inside_protocol);
    ("guardian_response_attribution_of_json", Reached_inside_protocol);
    ("response_usage_metadata_of_json", Reached_inside_protocol);
    ("agent_path_of_string_result", Reached_inside_protocol);
    ("session_collab_event_gate", Gate_connected_round60);
  ]

(* Gate sub-path: a session / collab-begin / raw-response
   event off the wire is only honoured when it parses
   strictly. *)
let session_collab_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false
let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = session_collab_event_gate (event tag fields)

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields

let session_fields =
  [
    ("session_id", J.String "session-1");
    ("thread_id", J.String "thread-1");
    ("model", J.String "gpt-5");
    ("model_provider_id", J.String "openai");
    ("approval_policy", J.String "never");
    ("approvals_reviewer", J.String "user");
    ("permission_profile", obj [ ("type", J.String "disabled") ]);
    ("cwd", J.String "/work");
    ("reasoning_effort", J.String "medium");
    ("rollout_path", J.String "/tmp/rollout.jsonl");
  ]

let dynamic_fields =
  [
    ("callId", J.String "call-1");
    ("turnId", J.String "turn-1");
    ("startedAtMs", J.Number "1000");
    ("namespace", J.String "ns");
    ("tool", J.String "lookup");
    ("arguments", obj [ ("q", J.String "x") ]);
  ]

let raw_item_fields =
  [
    ( "item",
      obj
        [
          ("type", J.String "message");
          ("role", J.String "user");
          ( "content",
            J.Array
              [ obj [ ("type", J.String "input_text");
                      ("text", J.String "hi") ] ] );
        ] );
  ]

let usage_fields =
  [
    ("input_tokens", J.Number "10");
    ("cached_input_tokens", J.Number "2");
    ("output_tokens", J.Number "5");
    ("reasoning_output_tokens", J.Number "1");
    ("total_tokens", J.Number "15");
  ]

let raw_completed_fields =
  [
    ("response_id", J.String "resp-1");
    ( "guardian",
      obj
        [
          ("parent_turn_id", J.String "turn-0");
          ("model", J.String "gpt-5");
          ("incomplete_error", J.Bool false);
        ] );
    ("token_usage", obj usage_fields);
    ( "usage_metadata",
      obj [ ("amount", J.String "0.01"); ("metadata", obj []) ] );
  ]

let private_fields =
  [
    ("thread_id", J.String "thread-1");
    ( "event",
      obj
        [
          ( "TurnAborted",
            obj
              [
                ("turn_id", J.String "turn-1");
                ("reason", J.String "interrupted");
              ] );
        ] );
  ]

let spawn_begin_fields =
  [
    ("call_id", J.String "call-1");
    ("started_at_ms", J.Number "1000");
    ("sender_thread_id", J.String "thread-1");
    ("prompt", J.String "do it");
    ("model", J.String "gpt-5");
    ("reasoning_effort", J.String "high");
  ]

let interaction_begin_fields =
  [
    ("call_id", J.String "call-1");
    ("started_at_ms", J.Number "1000");
    ("sender_thread_id", J.String "thread-1");
    ("receiver_thread_id", J.String "thread-2");
    ("prompt", J.String "status?");
  ]

let close_begin_fields =
  [
    ("call_id", J.String "call-1");
    ("started_at_ms", J.Number "1000");
    ("sender_thread_id", J.String "thread-1");
    ("receiver_thread_id", J.String "thread-2");
  ]

let resume_begin_fields =
  close_begin_fields
  @ [
      ("receiver_agent_nickname", J.String "worker");
      ("receiver_agent_role", J.String "explorer");
    ]

let sub_agent_fields =
  [
    ("model", J.String "gpt-5");
    ("reasoning_effort", J.String "high");
    ("event_id", J.String "event-1");
    ("occurred_at_ms", J.Number "1000");
    ("agent_thread_id", J.String "thread-2");
    ("agent_path", J.String "/root/worker_1");
    ("kind", J.String "started");
  ]

let checks =
  [
    ( "session identity and model are not fabricated empty",
      is_error
        (session_collab_event_gate
           (drop_field
              (("type", J.String "session_configured") :: session_fields)
              "session_id"))
      && is_error
           (gate "session_configured"
              (set_field session_fields "session_id" (J.Number "1")))
      && is_error
           (gate "session_configured" (without session_fields "model"))
      && is_error
           (gate "session_configured"
              (without session_fields "model_provider_id"))
      && is_error
           (gate "session_configured" (without session_fields "cwd"))
      && is_error
           (gate "session_configured"
              (set_field session_fields "cwd" J.Null)) );
    ( "session approval policy near-miss does not default on-request",
      is_error
        (gate "session_configured"
           (without session_fields "approval_policy"))
      && is_error
           (gate "session_configured"
              (set_field session_fields "approval_policy"
                 (J.String "neverr")))
      && is_error
           (gate "session_configured"
              (set_field session_fields "approval_policy" (J.Number "1")))
      && is_error
           (gate "session_configured"
              (set_field session_fields "approval_policy"
                 (obj [ ("granular", obj [ ("sandbox_approval", J.String "x") ]) ]))) );
    ( "session permission profile does not degrade to disabled",
      is_error
        (gate "session_configured"
           (set_field session_fields "permission_profile"
              (obj [ ("type", J.String "managed") ])))
      && is_error
           (gate "session_configured"
              (set_field session_fields "permission_profile"
                 (obj [ ("type", J.String "disabledd") ])))
      && is_error
           (gate "session_configured"
              (set_field session_fields "permission_profile"
                 (J.String "disabled")))
      && is_error
           (gate "session_configured"
              (set_field
                 (set_field session_fields "permission_profile"
                    (obj [ ("type", J.String "external") ]))
                 "sandbox_policy"
                 (obj [ ("type", J.String "read-only") ]))) );
    ( "session missing profile pair and malformed legacy policy error",
      is_error
        (gate "session_configured"
           (without session_fields "permission_profile"))
      && is_error
           (gate "session_configured"
              (set_field session_fields "permission_profile" J.Null))
      && is_error
           (gate "session_configured"
              (set_field
                 (without session_fields "permission_profile")
                 "cwd" (J.String "/work")
              @ [ ("sandbox_policy", obj [ ("type", J.String "read-onlyy") ]) ]))
      && is_error
           (gate "session_configured"
              (without session_fields "permission_profile"
              @ [
                  ( "sandbox_policy",
                    obj
                      [
                        ("type", J.String "read-only");
                        ("network_access", J.String "yes");
                      ] );
                ])) );
    ( "session option fields are not cleared on wrong type",
      is_error
        (gate "session_configured"
           (session_fields @ [ ("forked_from_id", J.Number "1") ]))
      && is_error
           (gate "session_configured"
              (session_fields @ [ ("parent_thread_id", J.Bool true) ]))
      && is_error
           (gate "session_configured"
              (session_fields @ [ ("thread_name", J.Number "1") ]))
      && is_error
           (gate "session_configured"
              (session_fields @ [ ("service_tier", J.Number "1") ]))
      && is_error
           (gate "session_configured"
              (set_field session_fields "rollout_path" (J.Number "1")))
      && is_error
           (gate "session_configured"
              (set_field session_fields "thread_id" (J.Number "1"))) );
    ( "session reviewer source and effort are strict",
      is_error
        (gate "session_configured"
           (set_field session_fields "approvals_reviewer"
              (J.String "userr")))
      && is_error
           (gate "session_configured"
              (session_fields @ [ ("thread_source", J.Number "1") ]))
      && is_error
           (gate "session_configured"
              (set_field session_fields "reasoning_effort" (J.Number "1")))
      && is_error
           (gate "session_configured"
              (set_field session_fields "reasoning_effort" (J.String ""))) );
    ( "session active profile and network proxy nested are strict",
      is_error
        (gate "session_configured"
           (session_fields @ [ ("active_permission_profile", obj []) ]))
      && is_error
           (gate "session_configured"
              (session_fields
              @ [
                  ( "active_permission_profile",
                    obj [ ("id", J.String "p"); ("extends", J.Number "1") ] );
                ]))
      && is_error
           (gate "session_configured"
              (session_fields
              @ [
                  ( "network_proxy",
                    obj [ ("http_addr", J.String "127.0.0.1:1") ] );
                ]))
      && is_error
           (gate "session_configured"
              (session_fields
              @ [
                  ( "network_proxy",
                    obj
                      [
                        ("http_addr", J.Number "1");
                        ("socks_addr", J.String "127.0.0.1:2");
                      ] );
                ]))
      && is_error
           (gate "session_configured"
              (session_fields @ [ ("network_proxy", J.String "x") ])) );
    ( "dynamic request identity requires camelCase wire",
      is_error
        (gate "dynamic_tool_call_request" (without dynamic_fields "callId"))
      && is_error
           (gate "dynamic_tool_call_request"
              (without dynamic_fields "callId"
              @ [ ("call_id", J.String "call-1") ]))
      && is_error
           (gate "dynamic_tool_call_request" (without dynamic_fields "tool"))
      && is_error
           (gate "dynamic_tool_call_request"
              (set_field dynamic_fields "turnId" (J.Number "1")))
      && is_error
           (gate "dynamic_tool_call_request"
              (set_field dynamic_fields "tool" J.Null)) );
    ( "dynamic request arguments and option fields are strict",
      is_error
        (gate "dynamic_tool_call_request"
           (without dynamic_fields "arguments"))
      && is_error
           (gate "dynamic_tool_call_request"
              (set_field dynamic_fields "namespace" (J.Number "1")))
      && is_error
           (gate "dynamic_tool_call_request"
              (set_field dynamic_fields "startedAtMs" (J.String "1000")))
      && is_error
           (gate "dynamic_tool_call_request"
              (set_field dynamic_fields "startedAtMs" (J.Number "1.5"))) );
    ( "raw response item is not fabricated other",
      is_error (gate "raw_response_item" [])
      && is_error (gate "raw_response_item" [ ("item", J.String "x") ])
      && is_error
           (gate "raw_response_item"
              [
                ( "item",
                  obj
                    [
                      ("type", J.String "message");
                      ("content", J.Array []);
                    ] );
              ])
      && is_error
           (gate "raw_response_item"
              [
                ( "item",
                  obj
                    [
                      ("type", J.String "message");
                      ("role", J.String "user");
                      ( "content",
                        J.Array [ obj [ ("type", J.String "input_text") ] ] );
                    ] );
              ]) );
    ( "raw response completed identity and token usage are strict",
      is_error
        (gate "raw_response_completed"
           (without raw_completed_fields "response_id"))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "response_id" (J.Number "1")))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "token_usage" (J.String "x")))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "token_usage"
                 (obj (without usage_fields "total_tokens"))))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "token_usage"
                 (obj
                    (set_field usage_fields "input_tokens"
                       (J.String "10"))))) );
    ( "raw response guardian and usage metadata nested are strict",
      is_error
        (gate "raw_response_completed"
           (set_field raw_completed_fields "guardian"
              (obj [ ("parent_turn_id", J.String "turn-0") ])))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "guardian"
                 (obj
                    [
                      ("parent_turn_id", J.String "turn-0");
                      ("model", J.String "gpt-5");
                      ("incomplete_error", J.String "no");
                    ])))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "guardian" (J.String "x")))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "usage_metadata"
                 (obj [ ("amount", J.Number "1") ])))
      && is_error
           (gate "raw_response_completed"
              (set_field raw_completed_fields "usage_metadata"
                 (J.String "x"))) );
    ( "private session payload is not fabricated aborted",
      is_error (gate "private_session_event" (without private_fields "thread_id"))
      && is_error
           (gate "private_session_event" (without private_fields "event"))
      && is_error
           (gate "private_session_event"
              (set_field private_fields "event" (obj [])))
      && is_error
           (gate "private_session_event"
              (set_field private_fields "event"
                 (obj [ ("FuturePayload", obj []) ])))
      && is_error
           (gate "private_session_event"
              (set_field private_fields "event"
                 (obj [ ("RecordedItem", obj []) ])))
      && is_error
           (gate "private_session_event"
              (set_field private_fields "thread_id" (J.Number "1"))) );
    ( "private session aborted reason near-miss does not default",
      is_error
        (gate "private_session_event"
           (set_field private_fields "event"
              (obj
                 [
                   ( "TurnAborted",
                     obj [ ("reason", J.String "budget_limit") ] );
                 ])))
      && is_error
           (gate "private_session_event"
              (set_field private_fields "event"
                 (obj [ ("TurnAborted", obj []) ])))
      && is_error
           (gate "private_session_event"
              (set_field private_fields "event"
                 (obj
                    [
                      ( "TurnAborted",
                        obj
                          [
                            ("turn_id", J.Number "1");
                            ("reason", J.String "interrupted");
                          ] );
                    ]))) );
    ( "collab spawn begin identity prompt and model are strict",
      is_error
        (gate "collab_agent_spawn_begin" (without spawn_begin_fields "call_id"))
      && is_error
           (gate "collab_agent_spawn_begin"
              (set_field spawn_begin_fields "sender_thread_id" (J.Number "1")))
      && is_error
           (gate "collab_agent_spawn_begin"
              (without spawn_begin_fields "prompt"))
      && is_error
           (gate "collab_agent_spawn_begin"
              (without spawn_begin_fields "model"))
      && is_error
           (gate "collab_agent_spawn_begin"
              (set_field spawn_begin_fields "started_at_ms"
                 (J.String "1000"))) );
    ( "collab spawn begin reasoning effort does not default medium",
      is_error
        (gate "collab_agent_spawn_begin"
           (without spawn_begin_fields "reasoning_effort"))
      && is_error
           (gate "collab_agent_spawn_begin"
              (set_field spawn_begin_fields "reasoning_effort"
                 (J.Number "1")))
      && is_error
           (gate "collab_agent_spawn_begin"
              (set_field spawn_begin_fields "reasoning_effort"
                 (J.String ""))) );
    ( "collab interaction begin receiver and prompt are strict",
      is_error
        (gate "collab_agent_interaction_begin"
           (without interaction_begin_fields "receiver_thread_id"))
      && is_error
           (gate "collab_agent_interaction_begin"
              (set_field interaction_begin_fields "prompt" (J.Number "1")))
      && is_error
           (gate "collab_agent_interaction_begin"
              (without interaction_begin_fields "sender_thread_id"))
      && is_error
           (gate "collab_agent_interaction_begin"
              (set_field interaction_begin_fields "started_at_ms"
                 (J.Number "1.5"))) );
    ( "collab close begin identity is not fabricated empty",
      is_error
        (gate "collab_close_begin" (without close_begin_fields "sender_thread_id"))
      && is_error
           (gate "collab_close_begin"
              (set_field close_begin_fields "receiver_thread_id" J.Null))
      && is_error
           (gate "collab_close_begin" (without close_begin_fields "call_id")) );
    ( "collab resume begin option fields are not cleared",
      is_error
        (gate "collab_resume_begin"
           (set_field resume_begin_fields "receiver_agent_nickname"
              (J.Number "1")))
      && is_error
           (gate "collab_resume_begin"
              (set_field resume_begin_fields "receiver_agent_role"
                 (J.Bool true)))
      && is_error
           (gate "collab_resume_begin"
              (without resume_begin_fields "receiver_thread_id")) );
    ( "sub agent activity identity and kind near-miss are strict",
      is_error
        (gate "sub_agent_activity" (without sub_agent_fields "event_id"))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "kind" (J.String "start")))
      && is_error
           (gate "sub_agent_activity" (without sub_agent_fields "kind"))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "agent_thread_id" (J.Number "1")))
      && is_error
           (gate "sub_agent_activity"
              (without sub_agent_fields "agent_thread_id")) );
    ( "sub agent activity agent path is validated",
      is_error
        (gate "sub_agent_activity"
           (set_field sub_agent_fields "agent_path" (J.String "/other")))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "agent_path"
                 (J.String "root/worker")))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "agent_path"
                 (J.String "/root/Worker")))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "agent_path" (J.String "/root/")))
      && is_error
           (gate "sub_agent_activity"
              (without sub_agent_fields "agent_path"))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "model" (J.Number "1")))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "reasoning_effort" (J.Number "1")))
      && is_error
           (gate "sub_agent_activity"
              (set_field sub_agent_fields "occurred_at_ms"
                 (J.String "1000"))) );
    ( "duplicate known fields do not let first spelling win",
      is_error
        (gate "session_configured"
           (session_fields @ [ ("model", J.String "other") ]))
      && is_error
           (gate "dynamic_tool_call_request"
              (dynamic_fields @ [ ("callId", J.String "call-2") ]))
      && is_error
           (gate "raw_response_completed"
              (raw_completed_fields @ [ ("response_id", J.String "r2") ]))
      && is_error
           (gate "private_session_event"
              (private_fields @ [ ("thread_id", J.String "thread-2") ]))
      && is_error
           (gate "collab_agent_spawn_begin"
              (spawn_begin_fields @ [ ("call_id", J.String "call-2") ]))
      && is_error
           (gate "sub_agent_activity"
              (sub_agent_fields @ [ ("kind", J.String "completed") ])) );
    ( "session collab upstream defaults control",
      is_ok
        (gate "session_configured" (without session_fields "thread_id"))
      && is_ok
           (gate "session_configured"
              (without session_fields "approvals_reviewer"))
      && is_ok
           (gate "session_configured"
              (without session_fields "permission_profile"
              @ [ ("sandbox_policy", obj [ ("type", J.String "read-only") ]) ]))
      && is_ok
           (gate "session_configured"
              (set_field session_fields "permission_profile" J.Null
              @ [ ("sandbox_policy", obj [ ("type", J.String "read-only") ]) ]))
      && is_ok
           (gate "session_configured"
              (session_fields @ [ ("thread_source", J.String "automation") ]))
      && is_ok
           (gate "dynamic_tool_call_request"
              (without (without dynamic_fields "startedAtMs") "namespace"))
      && is_ok
           (gate "collab_agent_spawn_begin"
              (without spawn_begin_fields "started_at_ms"))
      && is_ok
           (gate "sub_agent_activity"
              (without (without sub_agent_fields "occurred_at_ms") "model"))
      && is_ok
           (gate "raw_response_completed"
              [ ("response_id", J.String "resp-1") ])
      && is_ok
           (gate "raw_response_item"
              [ ("item", obj [ ("type", J.String "future_item") ]) ])
      && is_ok (gate "context_compacted" [])
      && is_ok (gate "shutdown_complete" []) );
    ( "session collab unknown extra fields control",
      is_ok
        (gate "session_configured"
           (session_fields @ [ ("future_field", J.Number "1") ]))
      && is_ok
           (gate "dynamic_tool_call_request"
              (dynamic_fields @ [ ("future_field", J.Bool true) ]))
      && is_ok
           (gate "collab_close_begin"
              (close_begin_fields @ [ ("future_field", J.Number "1") ]))
      && is_ok
           (gate "sub_agent_activity"
              (sub_agent_fields @ [ ("future_field", J.Number "1") ])) );
    ( "session collab gate subpath triggers strict path",
      is_error (gate "session_configured" [])
      && is_ok (gate "session_configured" session_fields)
      && is_ok (gate "dynamic_tool_call_request" dynamic_fields)
      && is_ok (gate "raw_response_item" raw_item_fields)
      && is_ok (gate "raw_response_completed" raw_completed_fields)
      && is_ok (gate "private_session_event" private_fields)
      && is_ok (gate "collab_agent_spawn_begin" spawn_begin_fields)
      && is_ok
           (gate "collab_agent_interaction_begin" interaction_begin_fields)
      && is_ok (gate "collab_close_begin" close_begin_fields)
      && is_ok (gate "collab_resume_begin" resume_begin_fields)
      && is_ok (gate "sub_agent_activity" sub_agent_fields)
      && List.length wiring_registry = 15 );
  ]

let check_count = List.length checks
