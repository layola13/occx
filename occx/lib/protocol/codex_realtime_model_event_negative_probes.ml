(* Protocol round 58: adversarial negative probes over the
   realtime / auth-recovery / model auxiliary event wire
   (auth_recovery_started / auth_recovery_completed,
   realtime_conversation_started /
   realtime_conversation_realtime /
   realtime_conversation_closed / realtime_conversation_sdp /
   realtime_conversation_list_voices_response, model_reroute,
   model_verification, turn_moderation_metadata,
   safety_buffering), continuing rounds 48-57. Primary
   occurrence census is complete; each probe is a wire that
   necessarily violates an upstream serde constraint
   (protocol.rs AuthRecoveryEvent,
   RealtimeConversationStartedEvent,
   RealtimeConversationRealtimeEvent,
   RealtimeConversationClosedEvent,
   RealtimeConversationSdpEvent,
   RealtimeConversationListVoicesResponseEvent,
   RealtimeVoicesList, RealtimeVoice, RealtimeEvent and its
   payload structs, RealtimeAudioFrame, ModelRerouteEvent,
   ModelVerificationEvent, TurnModerationMetadataEvent,
   SafetyBufferingEvent; realtime.rs RealtimeItem and its
   content arms) and asserts interception on the main path
   (event_msg_of_json, reached from rollout replay) or the
   gate sub-path, never a fail-open default: a missing
   provider / model / sdp identity must not be fabricated
   empty, a missing or malformed realtime payload must not
   degrade to a fabricated Error event, a missing voices
   list must not degrade to the builtin list, an unknown
   voice / version / reroute-reason / verification spelling
   must not be dropped or defaulted, a negative or
   out-of-range audio-frame integer (u32 / u16 upstream)
   must not pass, missing moderation metadata must not be
   fabricated as null, and a duplicate known field must not
   let the first spelling win. Controls pin the upstream
   defaults that do exist (Option fields missing-as-None,
   RealtimeVoicesList.v3 serde default, moderation metadata
   as an opaque Value where null is a real value,
   ConversationItemAdded as an opaque Value, unknown extra
   fields ignored, no deny_unknown_fields) so strictness
   does not overshoot. ococ overlap registered only;
   nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round58

let wiring_registry =
  [
    ("auth_recovery_event_of_json_result", Reached_inside_protocol);
    ( "realtime_conversation_started_event_of_json_result",
      Reached_inside_protocol );
    ( "realtime_conversation_realtime_event_of_json_result",
      Reached_inside_protocol );
    ( "realtime_conversation_closed_event_of_json_result",
      Reached_inside_protocol );
    ("realtime_conversation_sdp_event_of_json_result", Reached_inside_protocol);
    ( "realtime_conversation_list_voices_response_event_of_json_result",
      Reached_inside_protocol );
    ("model_reroute_event_of_json_result", Reached_inside_protocol);
    ("model_verification_event_of_json_result", Reached_inside_protocol);
    ("turn_moderation_metadata_event_of_json_result", Reached_inside_protocol);
    ("safety_buffering_event_of_json_result", Reached_inside_protocol);
    ("realtime_event_of_json", Reached_inside_protocol);
    ("realtime_voices_list_of_json", Reached_inside_protocol);
    ("realtime_item_of_json", Reached_inside_protocol);
    ("realtime_model_event_gate", Gate_connected_round58);
  ]

(* Gate sub-path: a realtime / model auxiliary event off the
   wire is only honoured when it parses strictly end to end. *)
let realtime_model_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let replace_field fields key value =
  obj (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)

let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = realtime_model_event_gate (event tag fields)
let strings xs = J.Array (List.map (fun s -> J.String s) xs)

let auth_fields =
  [ ("provider", J.String "openai"); ("message", J.String "refreshing") ]

let started_fields =
  [
    ("realtime_session_id", J.String "rt-1"); ("version", J.String "v3");
  ]

let closed_fields = [ ("reason", J.String "done") ]
let sdp_fields = [ ("sdp", J.String "v=0\r\n") ]

let payload_event body = [ ("payload", body) ]
let variant tag fields = obj [ (tag, obj fields) ]

let realtime_fields =
  payload_event
    (variant "InputTranscriptDelta" [ ("delta", J.String "hel") ])

let voices_fields =
  [
    ( "voices",
      obj
        [
          ("v1", strings [ "juniper"; "cove" ]);
          ("v2", strings [ "alloy"; "marin" ]);
          ("v3", strings [ "juniper"; "viola" ]);
          ("defaultV1", J.String "cove");
          ("defaultV2", J.String "marin");
        ] );
  ]

let reroute_fields =
  [
    ("from_model", J.String "gpt-a");
    ("to_model", J.String "gpt-b");
    ("reason", J.String "high_risk_cyber_activity");
  ]

let verification_fields =
  [ ("verifications", strings [ "trusted_access_for_cyber" ]) ]

let moderation_fields =
  [ ("metadata", obj [ ("flagged", J.Bool false) ]) ]

let safety_fields =
  [
    ("model", J.String "gpt-a");
    ("use_cases", strings [ "cyber" ]);
    ("reasons", strings [ "risk" ]);
    ("show_buffering_ui", J.Bool true);
    ("faster_model", J.String "gpt-fast");
  ]

let history_item_fields =
  [
    ("id", J.String "item-1");
    ("realtime_session_id", J.String "rt-1");
    ("type", J.String "transcript_segment");
    ("role", J.String "assistant");
    ("text", J.String "hello");
  ]

let checks =
  [
    ( "auth recovery identity is not fabricated empty",
      is_error
        (realtime_model_event_gate
           (drop_field
              (("type", J.String "auth_recovery_started") :: auth_fields)
              "provider"))
      && is_error
           (gate "auth_recovery_started"
              (List.map
                 (fun (k, v) ->
                   if k = "message" then (k, J.Number "1") else (k, v))
                 auth_fields))
      && is_error
           (realtime_model_event_gate
              (drop_field
                 (("type", J.String "auth_recovery_completed") :: auth_fields)
                 "message")) );
    ( "realtime started version is required and strict",
      is_error
        (realtime_model_event_gate
           (drop_field
              (("type", J.String "realtime_conversation_started")
              :: started_fields)
              "version"))
      && is_error
           (gate "realtime_conversation_started"
              (List.map
                 (fun (k, v) ->
                   if k = "version" then (k, J.String "v4") else (k, v))
                 started_fields))
      && is_error
           (gate "realtime_conversation_started"
              (List.map
                 (fun (k, v) ->
                   if k = "version" then (k, J.Number "3") else (k, v))
                 started_fields)) );
    ( "realtime started session id wrong type is not cleared",
      is_error
        (gate "realtime_conversation_started"
           (List.map
              (fun (k, v) ->
                if k = "realtime_session_id" then (k, J.Number "1")
                else (k, v))
              started_fields)) );
    ( "realtime closed reason wrong type is not cleared",
      is_error
        (gate "realtime_conversation_closed"
           [ ("reason", J.Number "1") ]) );
    ( "realtime sdp is not fabricated empty",
      is_error (gate "realtime_conversation_sdp" [])
      && is_error
           (gate "realtime_conversation_sdp" [ ("sdp", J.Bool true) ]) );
    ( "realtime payload is not fabricated as error event",
      is_error (gate "realtime_conversation_realtime" [])
      && is_error
           (gate "realtime_conversation_realtime"
              [ ("payload", J.String "x") ])
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event (variant "BogusVariant" [])))
      && is_error
           (gate "realtime_conversation_realtime"
              [ ( "payload",
                  obj
                    [
                      ("Error", J.String "boom");
                      ("InputTranscriptDelta", obj [ ("delta", J.String "x") ]);
                    ] ) ]) );
    ( "realtime payload session updated identity strict",
      is_error
        (gate "realtime_conversation_realtime"
           (payload_event
              (variant "SessionUpdated"
                 [ ("instructions", J.String "be brief") ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "SessionUpdated"
                    [
                      ("realtime_session_id", J.String "rt-1");
                      ("instructions", J.Number "1");
                    ]))) );
    ( "realtime payload transcript text is not fabricated",
      is_error
        (gate "realtime_conversation_realtime"
           (payload_event (variant "InputTranscriptDelta" [])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "OutputTranscriptDone"
                    [ ("text", J.Number "1") ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "HistoryTranscriptDelta"
                    [ ("delta", J.String "x") ]))) );
    ( "realtime payload audio frame integers are bounded",
      is_error
        (gate "realtime_conversation_realtime"
           (payload_event
              (variant "AudioOut"
                 [
                   ("sample_rate", J.Number "24000");
                   ("num_channels", J.Number "1");
                 ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "AudioOut"
                    [
                      ("data", J.String "AAAA");
                      ("sample_rate", J.Number "-1");
                      ("num_channels", J.Number "1");
                    ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "AudioOut"
                    [
                      ("data", J.String "AAAA");
                      ("sample_rate", J.Number "4294967296");
                      ("num_channels", J.Number "1");
                    ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "AudioOut"
                    [
                      ("data", J.String "AAAA");
                      ("sample_rate", J.Number "24000");
                      ("num_channels", J.Number "65536");
                    ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "AudioOut"
                    [
                      ("data", J.String "AAAA");
                      ("sample_rate", J.Number "24000");
                      ("num_channels", J.Number "1");
                      ("samples_per_channel", J.Number "-5");
                      ("item_id", J.Number "1");
                    ]))) );
    ( "realtime payload handoff and noop identity strict",
      is_error
        (gate "realtime_conversation_realtime"
           (payload_event
              (variant "HandoffRequested"
                 [
                   ("item_id", J.String "item-1");
                   ("input_transcript", J.String "hi");
                   ("active_transcript", J.Array []);
                 ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "HandoffRequested"
                    [
                      ("handoff_id", J.String "h-1");
                      ("item_id", J.String "item-1");
                      ("input_transcript", J.String "hi");
                      ( "active_transcript",
                        J.Array
                          [ obj [ ("role", J.String "user") ] ] );
                    ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "NoopRequested"
                    [
                      ("call_id", J.Number "1");
                      ("item_id", J.String "item-1");
                    ]))) );
    ( "realtime payload response and conversation item strict",
      is_error
        (gate "realtime_conversation_realtime"
           (payload_event
              (variant "ResponseCreated"
                 [ ("response_id", J.Number "1") ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event (variant "ConversationItemDone" [])))
      && is_error
           (gate "realtime_conversation_realtime"
              [ ("payload", obj [ ("Error", J.Number "1") ]) ])
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "InputAudioSpeechStarted"
                    [ ("item_id", J.Bool true) ]))) );
    ( "realtime payload history item identity and content strict",
      is_error
        (gate "realtime_conversation_realtime"
           (payload_event
              (variant "HistoryItemStarted"
                 (List.tl history_item_fields))))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "HistoryItemStarted"
                    (List.map
                       (fun (k, v) ->
                         if k = "role" then (k, J.String "system")
                         else (k, v))
                       history_item_fields))))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "HistoryItemCompleted"
                    [
                      ("id", J.String "item-1");
                      ("realtime_session_id", J.String "rt-1");
                      ("type", J.String "realtime_session_closed");
                      ("outcome", J.String "endedd");
                      ("final_frame_sequence", J.Number "-1");
                    ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "HistoryItemStarted"
                    [
                      ("id", J.String "item-1");
                      ("realtime_session_id", J.String "rt-1");
                      ("observed_at_ms", J.String "now");
                      ("type", J.String "realtime_session_started");
                    ]))) );
    ( "list voices voices is not fabricated as builtin",
      is_error
        (gate "realtime_conversation_list_voices_response" [])
      && is_error
           (gate "realtime_conversation_list_voices_response"
              [ ("voices", J.String "all") ]) );
    ( "list voices voice lists are required and strict",
      is_error
        (gate "realtime_conversation_list_voices_response"
           [ ( "voices",
               obj
                 [
                   ("v2", strings [ "alloy" ]);
                   ("defaultV1", J.String "cove");
                   ("defaultV2", J.String "marin");
                 ] ) ])
      && is_error
           (gate "realtime_conversation_list_voices_response"
              [ ( "voices",
                  obj
                    [
                      ("v1", strings [ "alloyy" ]);
                      ("v2", strings [ "alloy" ]);
                      ("defaultV1", J.String "cove");
                      ("defaultV2", J.String "marin");
                    ] ) ])
      && is_error
           (gate "realtime_conversation_list_voices_response"
              [ ( "voices",
                  obj
                    [
                      ("v1", J.String "juniper");
                      ("v2", strings [ "alloy" ]);
                      ("defaultV1", J.String "cove");
                      ("defaultV2", J.String "marin");
                    ] ) ]) );
    ( "list voices defaults are required and strict",
      is_error
        (gate "realtime_conversation_list_voices_response"
           [ ( "voices",
               obj
                 [
                   ("v1", strings [ "juniper" ]);
                   ("v2", strings [ "alloy" ]);
                   ("defaultV2", J.String "marin");
                 ] ) ])
      && is_error
           (gate "realtime_conversation_list_voices_response"
              [ ( "voices",
                  obj
                    [
                      ("v1", strings [ "juniper" ]);
                      ("v2", strings [ "alloy" ]);
                      ("defaultV1", J.String "cove");
                      ("defaultV2", J.String "marinn");
                    ] ) ]) );
    ( "model reroute identity is not fabricated empty",
      is_error
        (realtime_model_event_gate
           (drop_field
              (("type", J.String "model_reroute") :: reroute_fields)
              "from_model"))
      && is_error
           (gate "model_reroute"
              (List.map
                 (fun (k, v) ->
                   if k = "to_model" then (k, J.Number "1") else (k, v))
                 reroute_fields)) );
    ( "model reroute reason near-miss is not defaulted",
      is_error
        (gate "model_reroute"
           (List.map
              (fun (k, v) ->
                if k = "reason" then (k, J.String "high_risk") else (k, v))
              reroute_fields))
      && is_error
           (realtime_model_event_gate
              (drop_field
                 (("type", J.String "model_reroute") :: reroute_fields)
                 "reason")) );
    ( "model verification list elements are not dropped",
      is_error (gate "model_verification" [])
      && is_error
           (gate "model_verification"
              [ ("verifications", J.String "trusted_access_for_cyber") ])
      && is_error
           (gate "model_verification"
              [ ("verifications", strings [ "trusted_access" ]) ])
      && is_error
           (gate "model_verification"
              [ ("verifications", J.Array [ J.Number "1" ]) ]) );
    ( "turn moderation metadata is not fabricated null",
      is_error (gate "turn_moderation_metadata" []) );
    ( "safety buffering model and ui flag strict",
      is_error
        (realtime_model_event_gate
           (drop_field
              (("type", J.String "safety_buffering") :: safety_fields)
              "model"))
      && is_error
           (gate "safety_buffering"
              (List.map
                 (fun (k, v) ->
                   if k = "show_buffering_ui" then (k, J.String "yes")
                   else (k, v))
                 safety_fields))
      && is_error
           (realtime_model_event_gate
              (drop_field
                 (("type", J.String "safety_buffering") :: safety_fields)
                 "show_buffering_ui")) );
    ( "safety buffering string lists are not zeroed",
      is_error
        (realtime_model_event_gate
           (drop_field
              (("type", J.String "safety_buffering") :: safety_fields)
              "use_cases"))
      && is_error
           (gate "safety_buffering"
              (List.map
                 (fun (k, v) ->
                   if k = "use_cases" then
                     (k, J.Array [ J.String "cyber"; J.Number "1" ])
                   else (k, v))
                 safety_fields))
      && is_error
           (gate "safety_buffering"
              (List.map
                 (fun (k, v) ->
                   if k = "reasons" then (k, J.String "risk") else (k, v))
                 safety_fields)) );
    ( "safety buffering faster model wrong type is not cleared",
      is_error
        (gate "safety_buffering"
           (List.map
              (fun (k, v) ->
                if k = "faster_model" then (k, J.Number "1") else (k, v))
              safety_fields)) );
    ( "duplicate known fields do not let first spelling win",
      is_error
        (realtime_model_event_gate
           (obj
              (("type", J.String "auth_recovery_started")
              :: auth_fields
              @ [ ("provider", J.String "other") ])))
      && is_error
           (realtime_model_event_gate
              (obj
                 (("type", J.String "realtime_conversation_started")
                 :: started_fields
                 @ [ ("version", J.String "v2") ])))
      && is_error
           (realtime_model_event_gate
              (obj
                 (("type", J.String "model_reroute") :: reroute_fields
                 @ [ ("reason", J.String "high_risk_cyber_activity") ])))
      && is_error
           (realtime_model_event_gate
              (obj
                 (("type", J.String "safety_buffering") :: safety_fields
                 @ [ ("model", J.String "gpt-z") ])))
      && is_error
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "InputTranscriptDelta"
                    [
                      ("delta", J.String "a"); ("delta", J.String "b");
                    ])))
      && is_error
           (realtime_model_event_gate
              (obj
                 (("type", J.String "turn_moderation_metadata")
                 :: moderation_fields
                 @ [ ("metadata", J.Null) ]))) );
    ( "realtime model upstream defaults control",
      is_ok
        (gate "realtime_conversation_started"
           [ ("version", J.String "v2") ])
      && is_ok (gate "realtime_conversation_closed" [])
      && is_ok
           (realtime_model_event_gate
              (drop_field
                 (("type", J.String "safety_buffering") :: safety_fields)
                 "faster_model"))
      && is_ok
           (gate "realtime_conversation_list_voices_response"
              [ ( "voices",
                  obj
                    [
                      ("v1", strings [ "juniper" ]);
                      ("v2", strings [ "alloy" ]);
                      ("defaultV1", J.String "cove");
                      ("defaultV2", J.String "marin");
                    ] ) ])
      && is_ok (gate "turn_moderation_metadata" [ ("metadata", J.Null) ])
      && is_ok
           (gate "realtime_conversation_realtime"
              [ ("payload", obj [ ("ConversationItemAdded", J.Number "1") ]) ])
      && is_ok
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "SessionUpdated"
                    [ ("realtime_session_id", J.String "rt-1") ]))) );
    ( "realtime model unknown extra fields control",
      is_ok
        (gate "auth_recovery_started"
           (auth_fields @ [ ("future_field", J.Number "1") ]))
      && is_ok
           (gate "safety_buffering"
              (safety_fields @ [ ("future_field", J.Bool true) ]))
      && is_ok
           (gate "realtime_conversation_realtime"
              (payload_event
                 (variant "InputTranscriptDelta"
                    [
                      ("delta", J.String "x");
                      ("future_field", J.Number "1");
                    ]))) );
    ( "realtime model gate subpath triggers strict path",
      is_error (gate "realtime_conversation_sdp" [])
      && is_ok (gate "auth_recovery_started" auth_fields)
      && is_ok (gate "auth_recovery_completed" auth_fields)
      && is_ok (gate "realtime_conversation_started" started_fields)
      && is_ok (gate "realtime_conversation_realtime" realtime_fields)
      && is_ok (gate "realtime_conversation_closed" closed_fields)
      && is_ok (gate "realtime_conversation_sdp" sdp_fields)
      && is_ok
           (gate "realtime_conversation_list_voices_response" voices_fields)
      && is_ok (gate "model_reroute" reroute_fields)
      && is_ok (gate "model_verification" verification_fields)
      && is_ok (gate "turn_moderation_metadata" moderation_fields)
      && is_ok (gate "safety_buffering" safety_fields)
      && List.length wiring_registry = 14 );
  ]

let check_count = List.length checks
