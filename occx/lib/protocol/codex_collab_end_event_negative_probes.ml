(* Protocol round 61: adversarial negative probes over the
   collab end / waiting event wire
   (collab_agent_spawn_end, collab_agent_interaction_end,
   collab_waiting_begin, collab_waiting_end,
   collab_close_end, collab_resume_end), continuing rounds
   48-60. Primary occurrence census is complete; each probe
   is a wire that necessarily violates an upstream serde
   constraint (protocol.rs CollabAgentSpawnEndEvent,
   CollabAgentInteractionEndEvent, CollabWaitingBeginEvent,
   CollabWaitingEndEvent, CollabCloseEndEvent,
   CollabResumeEndEvent, CollabAgentRef,
   CollabAgentStatusEntry, AgentStatus) and asserts
   interception on the main path (event_msg_of_json,
   reached from rollout replay) or the gate sub-path, never
   a fail-open default: call / sender / receiver identity,
   prompt and model must not be fabricated empty, a missing
   reasoning_effort must not default to medium, Option
   nickname / role / new_thread_id must not be fabricated
   as Some "" on a wrong type, new_thread_id is a required
   Option upstream (no serde default) so absence is an
   error while null is None, receiver_thread_ids is a
   required Vec whose elements must not be fabricated
   empty, nested agent refs / status entries must not drop
   or first-win duplicate fields (agent_role alias
   agent_type included), an AgentStatus payload variant
   must carry exactly its typed payload, and a duplicate
   known field must not let the first spelling win.
   Controls pin the upstream defaults that do exist
   (started_at_ms / completed_at_ms serde defaults,
   nickname / role Option missing-as-None, receiver_agents
   / agent_statuses Vec defaults, agent_type alias alone,
   completed null payload, unknown extra fields ignored,
   no deny_unknown_fields) so strictness does not
   overshoot. Registered divergence, not probed: thread
   ids are UUIDs upstream, but the occx wire carries plain
   strings and established fixtures use non-UUID ids; the
   serde(skip) network_approval_resolved /
   permission_reply_error variants have no upstream wire
   form and stay Raw_event on decode. ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round61

let wiring_registry =
  [
    ("collab_agent_spawn_end_event_of_json_result", Reached_inside_protocol);
    ( "collab_agent_interaction_end_event_of_json_result",
      Reached_inside_protocol );
    ("collab_waiting_begin_event_of_json_result", Reached_inside_protocol);
    ("collab_waiting_end_event_of_json_result", Reached_inside_protocol);
    ("collab_close_end_event_of_json_result", Reached_inside_protocol);
    ("collab_resume_end_event_of_json_result", Reached_inside_protocol);
    ("collab_agent_ref_of_json", Reached_inside_protocol);
    ("collab_agent_status_entry_of_json", Reached_inside_protocol);
    ("agent_status_of_json", Reached_inside_protocol);
    ("agent_statuses_of_json", Reached_inside_protocol);
    ("collab_end_event_gate", Gate_connected_round61);
  ]

(* Gate sub-path: a collab end / waiting event off the wire
   is only honoured when it parses strictly. *)
let collab_end_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = collab_end_event_gate (event tag fields)

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields

let spawn_end_fields =
  [
    ("call_id", J.String "call-1");
    ("completed_at_ms", J.Number "2000");
    ("sender_thread_id", J.String "thread-1");
    ("new_thread_id", J.String "thread-2");
    ("new_agent_nickname", J.String "worker");
    ("new_agent_role", J.String "explorer");
    ("prompt", J.String "do it");
    ("model", J.String "gpt-5");
    ("reasoning_effort", J.String "medium");
    ("status", J.String "running");
  ]

let interaction_end_fields =
  [
    ("call_id", J.String "call-1");
    ("completed_at_ms", J.Number "2000");
    ("sender_thread_id", J.String "thread-1");
    ("receiver_thread_id", J.String "thread-2");
    ("receiver_agent_nickname", J.String "worker");
    ("receiver_agent_role", J.String "explorer");
    ("prompt", J.String "do it");
    ("status", obj [ ("completed", J.String "done") ]);
  ]

let waiting_begin_fields =
  [
    ("started_at_ms", J.Number "1000");
    ("sender_thread_id", J.String "thread-1");
    ( "receiver_thread_ids",
      J.Array [ J.String "thread-2"; J.String "thread-3" ] );
    ( "receiver_agents",
      J.Array
        [
          obj
            [
              ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
              ("agent_nickname", J.String "worker");
              ("agent_role", J.String "explorer");
            ];
        ] );
    ("call_id", J.String "call-1");
  ]

let waiting_end_fields =
  [
    ("sender_thread_id", J.String "thread-1");
    ("call_id", J.String "call-1");
    ("completed_at_ms", J.Number "2000");
    ( "agent_statuses",
      J.Array
        [
          obj
            [
              ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
              ("agent_nickname", J.String "worker");
              ("status", J.String "running");
            ];
        ] );
    ("statuses", obj [ ("00000000-0000-7000-8000-000000000002", J.String "running") ]);
  ]

let close_end_fields =
  [
    ("call_id", J.String "call-1");
    ("completed_at_ms", J.Number "2000");
    ("sender_thread_id", J.String "thread-1");
    ("receiver_thread_id", J.String "thread-2");
    ("receiver_agent_nickname", J.String "worker");
    ("receiver_agent_role", J.String "explorer");
    ("status", J.String "shutdown");
  ]

let resume_end_fields =
  set_field close_end_fields "status" (J.String "running")

let checks =
  [
    ( "collab spawn end identity is not fabricated",
      is_error (gate "collab_agent_spawn_end" (without spawn_end_fields "call_id"))
      && is_error
           (gate "collab_agent_spawn_end"
              (without spawn_end_fields "sender_thread_id"))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "call_id" (J.Number "1")))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "sender_thread_id" J.Null)) );
    ( "collab spawn end prompt and model are not fabricated",
      is_error (gate "collab_agent_spawn_end" (without spawn_end_fields "prompt"))
      && is_error (gate "collab_agent_spawn_end" (without spawn_end_fields "model"))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "prompt" (J.Bool true)))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "model" (J.Number "1"))) );
    ( "collab spawn end reasoning effort does not default to medium",
      is_error
        (gate "collab_agent_spawn_end"
           (without spawn_end_fields "reasoning_effort"))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "reasoning_effort" (J.Number "1")))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "reasoning_effort" J.Null)) );
    ( "collab spawn end option fields are not fabricated some-empty",
      is_error
        (gate "collab_agent_spawn_end"
           (without spawn_end_fields "new_thread_id"))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "new_thread_id" (J.Number "1")))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "new_agent_nickname" (J.Bool true)))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "new_agent_role" (J.Number "1"))) );
    ( "collab spawn end timestamp and status are strict",
      is_error
        (gate "collab_agent_spawn_end"
           (set_field spawn_end_fields "completed_at_ms" (J.String "2000")))
      && is_error
           (gate "collab_agent_spawn_end" (without spawn_end_fields "status"))
      && is_error
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "status" (J.String "runing"))) );
    ( "collab interaction end identity and prompt are not fabricated",
      is_error
        (gate "collab_agent_interaction_end"
           (without interaction_end_fields "call_id"))
      && is_error
           (gate "collab_agent_interaction_end"
              (without interaction_end_fields "receiver_thread_id"))
      && is_error
           (gate "collab_agent_interaction_end"
              (without interaction_end_fields "prompt"))
      && is_error
           (gate "collab_agent_interaction_end"
              (set_field interaction_end_fields "sender_thread_id"
                 (J.Number "1"))) );
    ( "collab interaction end option fields are not fabricated",
      is_error
        (gate "collab_agent_interaction_end"
           (set_field interaction_end_fields "receiver_agent_nickname"
              (J.Number "1")))
      && is_error
           (gate "collab_agent_interaction_end"
              (set_field interaction_end_fields "receiver_agent_role"
                 (J.Bool true)))
      && is_error
           (gate "collab_agent_interaction_end"
              (set_field interaction_end_fields "completed_at_ms"
                 (J.String "2000"))) );
    ( "collab waiting begin identity is not fabricated",
      is_error
        (gate "collab_waiting_begin" (without waiting_begin_fields "call_id"))
      && is_error
           (gate "collab_waiting_begin"
              (without waiting_begin_fields "sender_thread_id"))
      && is_error
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "started_at_ms"
                 (J.String "1000"))) );
    ( "collab waiting begin receiver ids are a required string vec",
      is_error
        (gate "collab_waiting_begin"
           (without waiting_begin_fields "receiver_thread_ids"))
      && is_error
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "receiver_thread_ids"
                 (J.String "thread-2")))
      && is_error
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "receiver_thread_ids"
                 (J.Array [ J.String "thread-2"; J.Number "3" ])))
      && is_error
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "receiver_thread_ids" J.Null)) );
    ( "collab waiting begin agent refs are strict",
      is_error
        (gate "collab_waiting_begin"
           (set_field waiting_begin_fields "receiver_agents"
              (J.Array [ obj [ ("agent_nickname", J.String "worker") ] ])))
      && is_error
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "receiver_agents"
                 (J.Array
                    [
                      obj
                        [
                          ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
                          ("agent_nickname", J.Number "1");
                        ];
                    ])))
      && is_error
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "receiver_agents"
                 (J.String "thread-2"))) );
    ( "collab waiting begin agent ref alias and duplicates are strict",
      is_error
        (gate "collab_waiting_begin"
           (set_field waiting_begin_fields "receiver_agents"
              (J.Array
                 [
                   obj
                     [
                       ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
                       ("agent_role", J.String "explorer");
                       ("agent_type", J.String "worker");
                     ];
                 ])))
      && is_error
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "receiver_agents"
                 (J.Array
                    [
                      obj
                        [
                          ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
                          ("thread_id", J.String "thread-3");
                        ];
                    ]))) );
    ( "collab waiting end identity is not fabricated",
      is_error
        (gate "collab_waiting_end" (without waiting_end_fields "call_id"))
      && is_error
           (gate "collab_waiting_end"
              (without waiting_end_fields "sender_thread_id"))
      && is_error
           (gate "collab_waiting_end"
              (set_field waiting_end_fields "completed_at_ms"
                 (J.String "2000"))) );
    ( "collab waiting end statuses map is required and strict",
      is_error
        (gate "collab_waiting_end" (without waiting_end_fields "statuses"))
      && is_error
           (gate "collab_waiting_end"
              (set_field waiting_end_fields "statuses"
                 (obj [ ("00000000-0000-7000-8000-000000000002", J.String "runing") ])))
      && is_error
           (gate "collab_waiting_end"
              (set_field waiting_end_fields "statuses"
                 (J.Array [ J.String "running" ]))) );
    ( "collab waiting end agent status entries are strict",
      is_error
        (gate "collab_waiting_end"
           (set_field waiting_end_fields "agent_statuses"
              (J.Array [ obj [ ("thread_id", J.String "00000000-0000-7000-8000-000000000002") ] ])))
      && is_error
           (gate "collab_waiting_end"
              (set_field waiting_end_fields "agent_statuses"
                 (J.Array
                    [
                      obj
                        [
                          ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
                          ("status", J.String "runing");
                        ];
                    ])))
      && is_error
           (gate "collab_waiting_end"
              (set_field waiting_end_fields "agent_statuses"
                 (J.String "thread-2"))) );
    ( "collab waiting end entry alias and duplicates are strict",
      is_error
        (gate "collab_waiting_end"
           (set_field waiting_end_fields "agent_statuses"
              (J.Array
                 [
                   obj
                     [
                       ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
                       ("agent_role", J.String "explorer");
                       ("agent_type", J.String "worker");
                       ("status", J.String "running");
                     ];
                 ])))
      && is_error
           (gate "collab_waiting_end"
              (set_field waiting_end_fields "agent_statuses"
                 (J.Array
                    [
                      obj
                        [
                          ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
                          ("status", J.String "running");
                          ("status", J.String "shutdown");
                        ];
                    ]))) );
    ( "collab close end identity is not fabricated",
      is_error (gate "collab_close_end" (without close_end_fields "call_id"))
      && is_error
           (gate "collab_close_end"
              (without close_end_fields "receiver_thread_id"))
      && is_error
           (gate "collab_close_end"
              (set_field close_end_fields "sender_thread_id" (J.Number "1")))
      && is_error
           (gate "collab_close_end"
              (set_field close_end_fields "completed_at_ms"
                 (J.String "2000"))) );
    ( "collab close end option fields are not fabricated",
      is_error
        (gate "collab_close_end"
           (set_field close_end_fields "receiver_agent_nickname"
              (J.Number "1")))
      && is_error
           (gate "collab_close_end"
              (set_field close_end_fields "receiver_agent_role" (J.Bool true))) );
    ( "collab resume end identity is not fabricated",
      is_error (gate "collab_resume_end" (without resume_end_fields "call_id"))
      && is_error
           (gate "collab_resume_end"
              (without resume_end_fields "receiver_thread_id"))
      && is_error
           (gate "collab_resume_end"
              (set_field resume_end_fields "sender_thread_id" J.Null))
      && is_error
           (gate "collab_resume_end"
              (set_field resume_end_fields "completed_at_ms" (J.Bool true))) );
    ( "collab resume end option fields are not fabricated",
      is_error
        (gate "collab_resume_end"
           (set_field resume_end_fields "receiver_agent_nickname"
              (J.Number "1")))
      && is_error
           (gate "collab_resume_end"
              (set_field resume_end_fields "receiver_agent_role"
                 (J.Array []))) );
    ( "agent status payload variants carry exactly their payload",
      is_error
        (gate "collab_close_end"
           (set_field close_end_fields "status"
              (obj [ ("completed", J.Number "1") ])))
      && is_error
           (gate "collab_close_end"
              (set_field close_end_fields "status"
                 (obj [ ("errored", J.Null) ])))
      && is_error
           (gate "collab_close_end"
              (set_field close_end_fields "status"
                 (obj
                    [
                      ("completed", J.String "done");
                      ("errored", J.String "boom");
                    ])))
      && is_error
           (gate "collab_close_end"
              (set_field close_end_fields "status" (J.String "completed")))
      && is_error
           (gate "collab_close_end"
              (set_field close_end_fields "status"
                 (obj [ ("unknown", J.String "x") ]))) );
    ( "duplicate known fields do not let first spelling win",
      is_error
        (gate "collab_agent_spawn_end"
           (spawn_end_fields @ [ ("model", J.String "other") ]))
      && is_error
           (gate "collab_agent_interaction_end"
              (interaction_end_fields @ [ ("prompt", J.String "other") ]))
      && is_error
           (gate "collab_waiting_begin"
              (waiting_begin_fields @ [ ("call_id", J.String "call-2") ]))
      && is_error
           (gate "collab_waiting_end"
              (waiting_end_fields @ [ ("statuses", obj []) ]))
      && is_error
           (gate "collab_close_end"
              (close_end_fields @ [ ("status", J.String "running") ]))
      && is_error
           (gate "collab_resume_end"
              (resume_end_fields @ [ ("call_id", J.String "call-2") ])) );
    ( "collab end upstream defaults control",
      is_ok
        (gate "collab_agent_spawn_end"
           (without
              (without
                 (without spawn_end_fields "completed_at_ms")
                 "new_agent_nickname")
              "new_agent_role"))
      && is_ok
           (gate "collab_agent_spawn_end"
              (set_field spawn_end_fields "new_thread_id" J.Null))
      && is_ok
           (gate "collab_waiting_begin"
              (without
                 (without waiting_begin_fields "started_at_ms")
                 "receiver_agents"))
      && is_ok
           (gate "collab_waiting_begin"
              (set_field waiting_begin_fields "receiver_agents"
                 (J.Array
                    [
                      obj
                        [
                          ("thread_id", J.String "00000000-0000-7000-8000-000000000002");
                          ("agent_type", J.String "explorer");
                        ];
                    ])))
      && is_ok
           (gate "collab_waiting_end"
              (without
                 (without waiting_end_fields "completed_at_ms")
                 "agent_statuses"))
      && is_ok
           (gate "collab_close_end"
              (set_field close_end_fields "status"
                 (obj [ ("completed", J.Null) ])))
      && is_ok
           (gate "collab_resume_end"
              (without
                 (without resume_end_fields "receiver_agent_nickname")
                 "receiver_agent_role")) );
    ( "collab end unknown extra fields control",
      is_ok
        (gate "collab_agent_spawn_end"
           (spawn_end_fields @ [ ("future_field", J.Number "1") ]))
      && is_ok
           (gate "collab_waiting_begin"
              (waiting_begin_fields @ [ ("future_field", J.Bool true) ]))
      && is_ok
           (gate "collab_waiting_end"
              (waiting_end_fields @ [ ("future_field", J.Number "1") ]))
      && is_ok
           (gate "collab_close_end"
              (close_end_fields @ [ ("future_field", J.String "x") ])) );
    ( "collab end gate subpath triggers strict path",
      is_error (gate "collab_agent_spawn_end" [])
      && is_ok (gate "collab_agent_spawn_end" spawn_end_fields)
      && is_ok (gate "collab_agent_interaction_end" interaction_end_fields)
      && is_ok (gate "collab_waiting_begin" waiting_begin_fields)
      && is_ok (gate "collab_waiting_end" waiting_end_fields)
      && is_ok (gate "collab_close_end" close_end_fields)
      && is_ok (gate "collab_resume_end" resume_end_fields)
      && List.length wiring_registry = 11 );
  ]

let check_count = List.length checks
