(* Protocol round 63: adversarial negative probes over the
   ResponseItem wire (protocol/src/models.rs ResponseItem /
   ContentItem / AgentMessageInputContent / ReasoningItem* /
   LocalShellCall+Action / WebSearchAction /
   FunctionCallOutputContentItem /
   InternalChatMessageMetadataPassthrough,
   models/item_metadata.rs, models/configuration_update.rs),
   continuing rounds 48-62. Primary occurrence census is
   complete and the rollout envelope closed in round 62; this
   round moves to the response item interior that rollout
   replay and provider history both honour. Each probe is a
   wire that necessarily violates an upstream serde constraint
   and asserts interception on the main path
   (Codex_models.response_item_of_json, reached from rollout
   replay / history projection) or the gate sub-path, never a
   fail-open default: required Option fields without a serde
   default (reasoning encrypted_content, the three call_id
   slots, LocalShellExecAction options) must not be fabricated
   as None when absent, duplicate known fields must not let
   the first spelling win on any arm or nested content, forged
   passthrough host records (cell_id / executed_tool_calls /
   tool_calls_complete, skip_deserializing upstream) must not
   survive a reload, and malformed content_item_metadata must
   degrade to None (DefaultOnError) instead of being retained
   as fabricated attribution. Controls pin the upstream
   defaults that do exist (defaulted Option fields absent,
   required Option fields null, unknown tag -> Other via
   serde(other), unknown extra / duplicate unknown fields
   ignored, passthrough ignored on arms that do not carry it,
   untagged image/audio reference fallback, DefaultOnError
   degradation of content_token_count / content_item_kinds,
   compaction_summary alias, custom reasoning effort) so
   strictness does not overshoot. Registered divergence, not
   probed: an unknown future tag keeps the raw object in
   Other_item where upstream serde(other) drops the payload.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Models = Codex_models

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* response_item_of_json, rollout replay *)
  | Gate_connected_round63

let wiring_registry =
  [
    ("response_item_of_json", Reached_inside_protocol);
    ("content_item_of_json", Reached_inside_protocol);
    ("agent_content_of_json", Reached_inside_protocol);
    ("reasoning_summary_item_of_json", Reached_inside_protocol);
    ("reasoning_content_item_of_json", Reached_inside_protocol);
    ("local_shell_action_of_json", Reached_inside_protocol);
    ("web_search_action_of_json", Reached_inside_protocol);
    ("fco_item_of_json", Reached_inside_protocol);
    ("image_reference_of_json", Reached_inside_protocol);
    ("audio_reference_of_json", Reached_inside_protocol);
    ("passthrough_of_json_result", Reached_inside_protocol);
    ("configuration_reasoning_of_json", Reached_inside_protocol);
    ("response_item_gate", Gate_connected_round63);
  ]

(* Gate sub-path: a response item off the wire is only honoured
   when it parses strictly. *)
let response_item_gate json = Models.response_item_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let gate fields = response_item_gate (obj fields)

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields

let dup fields key value = fields @ [ (key, value) ]

(* duplicate a field the fixture does not already carry *)
let dup2 fields key value = fields @ [ (key, value); (key, value) ]

let pt = "internal_chat_message_metadata_passthrough"

let text_content =
  J.Array
    [ obj [ ("type", J.String "input_text"); ("text", J.String "hi") ] ]

let message_fields =
  [
    ("type", J.String "message");
    ("role", J.String "user");
    ("content", text_content);
  ]

let agent_fields =
  [
    ("type", J.String "agent_message");
    ("author", J.String "/root");
    ("recipient", J.String "/root/worker");
    ("content", text_content);
  ]

let reasoning_fields =
  [
    ("type", J.String "reasoning");
    ( "summary",
      J.Array
        [
          obj
            [
              ("type", J.String "summary_text"); ("text", J.String "sum");
            ];
        ] );
    ("encrypted_content", J.Null);
  ]

let shell_action_fields =
  [
    ("type", J.String "exec");
    ("command", J.Array [ J.String "ls" ]);
    ("timeout_ms", J.Null);
    ("working_directory", J.Null);
    ("env", J.Null);
    ("user", J.Null);
  ]

let local_shell_fields =
  [
    ("type", J.String "local_shell_call");
    ("call_id", J.Null);
    ("status", J.String "completed");
    ("action", obj shell_action_fields);
  ]

let function_call_fields =
  [
    ("type", J.String "function_call");
    ("name", J.String "lookup");
    ("arguments", J.String "{}");
    ("call_id", J.String "call-1");
  ]

let tool_search_call_fields =
  [
    ("type", J.String "tool_search_call");
    ("call_id", J.Null);
    ("execution", J.String "client");
    ("arguments", obj []);
  ]

let function_output_fields =
  [
    ("type", J.String "function_call_output");
    ("call_id", J.String "call-1");
    ("output", J.String "done");
  ]

let custom_call_fields =
  [
    ("type", J.String "custom_tool_call");
    ("call_id", J.String "call-1");
    ("name", J.String "apply_patch");
    ("input", J.String "*** Begin Patch");
  ]

let custom_output_fields =
  [
    ("type", J.String "custom_tool_call_output");
    ("call_id", J.String "call-1");
    ("output", J.String "done");
  ]

let tool_search_output_fields =
  [
    ("type", J.String "tool_search_output");
    ("call_id", J.Null);
    ("status", J.String "completed");
    ("execution", J.String "client");
    ("tools", J.Array []);
  ]

let web_search_fields =
  [
    ("type", J.String "web_search_call");
    ( "action",
      obj [ ("type", J.String "search"); ("query", J.String "weather") ] );
  ]

let image_gen_fields =
  [
    ("type", J.String "image_generation_call");
    ("status", J.String "completed");
    ("result", J.String "base64");
  ]

let additional_tools_fields =
  [
    ("type", J.String "additional_tools");
    ("role", J.String "developer");
    ("tools", J.Array []);
  ]

let compaction_fields =
  [
    ("type", J.String "compaction");
    ("encrypted_content", J.String "cipher");
  ]

let configuration_fields =
  [
    ("type", J.String "configuration_update");
    ("reasoning", obj [ ("effort", J.String "high") ]);
  ]

let message_with_passthrough passthrough_fields =
  gate (message_fields @ [ (pt, obj passthrough_fields) ])

let passthrough_of result =
  match result with
  | Ok (Models.Message { passthrough = Some p; _ }) -> Some p
  | _ -> None

let checks =
  [
    ( "reasoning encrypted content is a required option",
      is_error (gate (without reasoning_fields "encrypted_content"))
      && is_error
           (gate
              (set_field reasoning_fields "encrypted_content"
                 (J.Number "1")))
      && is_ok (gate reasoning_fields)
      && is_ok
           (gate
              (set_field reasoning_fields "encrypted_content"
                 (J.String "cipher"))) );
    ( "required option call ids are not fabricated none",
      is_error (gate (without local_shell_fields "call_id"))
      && is_error (gate (without tool_search_call_fields "call_id"))
      && is_error (gate (without tool_search_output_fields "call_id"))
      && is_ok (gate local_shell_fields)
      && is_ok (gate tool_search_call_fields)
      && is_ok (gate tool_search_output_fields) );
    ( "local shell action options are required options",
      List.for_all
        (fun key ->
          is_error
            (gate
               (set_field local_shell_fields "action"
                  (obj (without shell_action_fields key)))))
        [ "timeout_ms"; "working_directory"; "env"; "user" ]
      && is_ok (gate local_shell_fields) );
    ( "duplicate response item tag does not let first win",
      is_error (gate (dup message_fields "type" (J.String "function_call")))
      && is_error
           (gate
              [
                ("type", J.String "compaction_trigger");
                ("type", J.String "compaction_trigger");
              ])
      && is_error
           (gate (dup compaction_fields "type" (J.String "compaction"))) );
    ( "duplicate message arm fields are strict",
      is_error (gate (dup message_fields "role" (J.String "assistant")))
      && is_error (gate (dup message_fields "content" (J.Array [])))
      && is_error (gate (dup2 message_fields "id" (J.String "msg-1")))
      && is_error
           (gate (dup2 message_fields "phase" (J.String "commentary")))
      && is_error (gate (dup2 message_fields pt (obj [])))
      && is_error
           (gate (dup2 message_fields "encrypted_content" (J.String "x"))) );
    ( "duplicate function call arm fields are strict",
      is_error (gate (dup function_call_fields "name" (J.String "other")))
      && is_error
           (gate (dup function_call_fields "arguments" (J.String "[]")))
      && is_error
           (gate (dup function_call_fields "call_id" (J.String "call-2")))
      && is_error
           (gate (dup2 function_call_fields "namespace" (J.String "ns")))
      && is_error
           (gate
              (dup2 function_call_fields "encrypted_function_args"
                 (J.Array [])))
      && is_error (gate (dup2 function_call_fields "status" (J.String "x"))) );
    ( "duplicate tool output arm fields are strict",
      is_error
        (gate (dup function_output_fields "output" (J.String "other")))
      && is_error
           (gate (dup function_output_fields "call_id" (J.String "call-2")))
      && is_error (gate (dup2 function_output_fields "name" (J.String "x")))
      && is_error
           (gate (dup custom_output_fields "output" (J.String "other")))
      && is_error
           (gate (dup custom_call_fields "input" (J.String "other")))
      && is_error (gate (dup custom_call_fields "name" (J.String "other"))) );
    ( "duplicate agent reasoning additional arm fields are strict",
      is_error (gate (dup agent_fields "author" (J.String "/other")))
      && is_error (gate (dup agent_fields "content" (J.Array [])))
      && is_error (gate (dup reasoning_fields "summary" (J.Array [])))
      && is_error
           (gate (dup reasoning_fields "encrypted_content" (J.String "x")))
      && is_error (gate (dup additional_tools_fields "role" (J.String "x")))
      && is_error (gate (dup additional_tools_fields "tools" (J.Array []))) );
    ( "duplicate remaining arm fields are strict",
      is_error (gate (dup local_shell_fields "status" (J.String "x")))
      && is_error (gate (dup local_shell_fields "action" (obj [])))
      && is_error
           (gate (dup tool_search_call_fields "execution" (J.String "x")))
      && is_error (gate (dup tool_search_output_fields "tools" (J.Array [])))
      && is_error (gate (dup web_search_fields "action" J.Null))
      && is_error (gate (dup image_gen_fields "result" (J.String "other")))
      && is_error
           (gate (dup compaction_fields "encrypted_content" (J.String "x")))
      && is_error
           (gate
              [
                ("type", J.String "context_compaction");
                ("encrypted_content", J.String "a");
                ("encrypted_content", J.String "b");
              ])
      && is_error
           (gate
              (dup configuration_fields "reasoning"
                 (obj [ ("effort", J.String "low") ]))) );
    ( "duplicate content item fields are strict",
      is_error
        (gate
           (set_field message_fields "content"
              (J.Array
                 [
                   obj
                     [
                       ("type", J.String "input_text");
                       ("text", J.String "hi");
                       ("text", J.String "bye");
                     ];
                 ])))
      && is_error
           (gate
              (set_field message_fields "content"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "output_text");
                          ("text", J.String "hi");
                          ("annotations", J.Array []);
                          ("annotations", J.Array []);
                        ];
                    ])))
      && is_error
           (gate
              (set_field message_fields "content"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "input_image");
                          ("image_url", J.String "data:image/png;base64,x");
                          ("detail", J.String "low");
                          ("detail", J.String "high");
                        ];
                    ]))) );
    ( "duplicate agent and reasoning content fields are strict",
      is_error
        (gate
           (set_field agent_fields "content"
              (J.Array
                 [
                   obj
                     [
                       ("type", J.String "encrypted_content");
                       ("encrypted_content", J.String "a");
                       ("encrypted_content", J.String "b");
                     ];
                 ])))
      && is_error
           (gate
              (set_field reasoning_fields "summary"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "summary_text");
                          ("text", J.String "a");
                          ("text", J.String "b");
                        ];
                    ])))
      && is_error
           (gate
              (reasoning_fields
              @ [
                  ( "content",
                    J.Array
                      [
                        obj
                          [
                            ("type", J.String "reasoning_text");
                            ("text", J.String "a");
                            ("text", J.String "b");
                          ];
                      ] );
                ])) );
    ( "duplicate function output content fields are strict",
      is_error
        (gate
           (set_field function_output_fields "output"
              (J.Array
                 [
                   obj
                     [
                       ("type", J.String "input_text");
                       ("text", J.String "a");
                       ("text", J.String "b");
                     ];
                 ])))
      && is_error
           (gate
              (set_field function_output_fields "output"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "input_image");
                          ("file_id", J.String "file-1");
                          ("detail", J.String "low");
                          ("detail", J.String "high");
                        ];
                    ])))
      && is_error
           (gate
              (set_field custom_output_fields "output"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "encrypted_content");
                          ("encrypted_content", J.String "a");
                          ("encrypted_content", J.String "b");
                        ];
                    ]))) );
    ( "duplicate shell and web action fields are strict",
      is_error
        (gate
           (set_field local_shell_fields "action"
              (obj (dup shell_action_fields "command" (J.Array [])))))
      && is_error
           (gate
              (set_field local_shell_fields "action"
                 (obj (dup shell_action_fields "timeout_ms" (J.Number "1")))))
      && is_error
           (gate
              (set_field web_search_fields "action"
                 (obj
                    [
                      ("type", J.String "search");
                      ("query", J.String "a");
                      ("query", J.String "b");
                    ])))
      && is_error
           (gate
              (set_field web_search_fields "action"
                 (obj
                    [
                      ("type", J.String "find_in_page");
                      ("url", J.String "https://example.com");
                      ("pattern", J.String "a");
                      ("pattern", J.String "b");
                    ]))) );
    ( "duplicate passthrough strict fields are strict",
      is_error
        (message_with_passthrough
           [ ("turn_id", J.String "turn-1"); ("turn_id", J.String "turn-2") ])
      && is_error
           (message_with_passthrough
              [
                ("create_time", J.Number "1.5");
                ("create_time", J.Number "2.5");
              ])
      && is_error
           (message_with_passthrough [ ("turn_id", J.Number "1") ])
      && is_error
           (message_with_passthrough [ ("create_time", J.String "now") ]) );
    ( "forged passthrough host records do not survive reload",
      match
        passthrough_of
          (message_with_passthrough
             [
               ("turn_id", J.String "turn-1");
               ("cell_id", J.String "cell-1");
               ( "executed_tool_calls",
                 J.Array
                   [
                     obj
                       [
                         ("name", J.String "lookup");
                         ("arguments", obj []);
                       ];
                   ] );
               ("tool_calls_complete", J.Bool true);
             ])
      with
      | Some p ->
          p.Models.pt_cell_id = None
          && p.Models.pt_executed_tool_calls = None
          && p.Models.pt_tool_calls_complete = None
          && p.Models.pt_turn_id = Some "turn-1"
      | None -> false );
    ( "malformed content item metadata degrades to none",
      List.for_all
        (fun metadata ->
          match
            passthrough_of
              (message_with_passthrough
                 [ ("content_item_metadata", metadata) ])
          with
          | Some p -> p.Models.pt_content_item_metadata = None
          | None -> false)
        [
          J.Array [ J.Number "1" ];
          J.Array
            [
              obj
                [
                  ( "provenance",
                    obj [ ("type", J.String "forged_source") ] );
                ];
            ];
          J.Array
            [
              obj
                [
                  ( "provenance",
                    obj [ ("type", J.String "developer_instructions") ] );
                ];
            ];
          J.Array
            [
              obj
                [
                  ( "provenance",
                    obj
                      [
                        ("type", J.String "harness");
                        ("hook", J.String "yes");
                      ] );
                ];
            ];
          J.Array
            [
              obj
                [
                  ( "provenance",
                    obj
                      [
                        ("type", J.String "tool");
                        ("namespace", J.Number "1");
                      ] );
                ];
            ];
          J.Array [ obj [ ("harness_injected", J.String "yes") ] ];
          J.String "metadata";
        ]
      &&
      match
        passthrough_of
          (message_with_passthrough
             [
               ( "content_item_metadata",
                 J.Array
                   [
                     obj
                       [
                         ( "provenance",
                           obj [ ("type", J.String "user") ] );
                       ];
                   ] );
             ])
      with
      | Some p -> p.Models.pt_content_item_metadata <> None
      | None -> false );
    ( "passthrough default on error fields degrade control",
      match
        passthrough_of
          (message_with_passthrough
             [
               ("content_token_count", J.Number "-1");
               ( "content_item_kinds",
                 J.Array [ J.String "text"; J.Number "1" ] );
             ])
      with
      | Some p ->
          p.Models.pt_content_token_count = None
          && p.Models.pt_content_item_kinds = None
      | None -> false
      &&
      match
        passthrough_of
          (message_with_passthrough
             [
               ("content_token_count", J.Number "42");
               ("content_item_kinds", J.Array [ J.String "text" ]);
             ])
      with
      | Some p ->
          p.Models.pt_content_token_count = Some 42L
          && p.Models.pt_content_item_kinds = Some [ "text" ]
      | None -> false );
    ( "passthrough ignored on arms that do not carry it",
      is_ok (gate (additional_tools_fields @ [ (pt, J.String "forged") ]))
      && is_ok (gate (configuration_fields @ [ (pt, J.Number "1") ]))
      && is_ok
           (gate
              [
                ("type", J.String "compaction_trigger");
                (pt, J.String "forged");
              ])
      && is_ok
           (gate
              [
                ("type", J.String "future_item");
                (pt, J.String "forged");
              ])
      && is_error (gate (message_fields @ [ (pt, J.String "forged") ])) );
    ( "unknown tag and extra fields control",
      (match
         gate
           [
             ("type", J.String "future_item");
             ("payload", obj [ ("x", J.Number "1") ]);
           ]
       with
       | Ok (Models.Other_item _) -> true
       | _ -> false)
      && is_ok (gate (dup message_fields "future_field" (J.Bool true)))
      && is_ok
           (gate
              (message_fields
              @ [
                  ("future_field", J.Bool true);
                  ("future_field", J.Bool false);
                ])) );
    ( "untagged media reference duplicates and fallback",
      is_error
        (gate
           (set_field message_fields "content"
              (J.Array
                 [
                   obj
                     [
                       ("type", J.String "input_image");
                       ("image_url", J.String "data:image/png;base64,a");
                       ("image_url", J.String "data:image/png;base64,b");
                     ];
                 ])))
      && is_error
           (gate
              (set_field message_fields "content"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "input_audio");
                          ("file_id", J.String "file-1");
                          ("file_id", J.String "file-2");
                        ];
                    ])))
      && is_ok
           (gate
              (set_field message_fields "content"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "input_image");
                          ("image_url", J.Number "1");
                          ("file_id", J.String "file-1");
                        ];
                    ])))
      && is_ok
           (gate
              (set_field message_fields "content"
                 (J.Array
                    [
                      obj
                        [
                          ("type", J.String "input_image");
                          ("image_url", J.String "data:image/png;base64,a");
                          ("file_id", J.String "file-1");
                        ];
                    ]))) );
    ( "configuration update reasoning is strict",
      is_error (gate (without configuration_fields "reasoning"))
      && is_error
           (gate (set_field configuration_fields "reasoning" (obj [])))
      && is_error
           (gate
              (set_field configuration_fields "reasoning"
                 (obj [ ("effort", J.String "") ])))
      && is_error
           (gate
              (set_field configuration_fields "reasoning"
                 (obj
                    [
                      ("effort", J.String "high");
                      ("effort", J.String "low");
                    ])))
      && is_error
           (gate
              (set_field configuration_fields "reasoning"
                 (J.String "high")))
      && is_ok
           (gate
              (set_field configuration_fields "reasoning"
                 (obj [ ("effort", J.String "model_custom_effort") ]))) );
    ( "nested unknown content tags are strict",
      is_error
        (gate
           (set_field message_fields "content"
              (J.Array [ obj [ ("type", J.String "input_tex") ] ])))
      && is_error
           (gate
              (set_field agent_fields "content"
                 (J.Array [ obj [ ("type", J.String "output_text") ] ])))
      && is_error
           (gate
              (set_field reasoning_fields "summary"
                 (J.Array [ obj [ ("type", J.String "text") ] ])))
      && is_error
           (gate
              (set_field function_output_fields "output"
                 (J.Array [ obj [ ("type", J.String "output_text") ] ])))
      && is_error (gate [ ("role", J.String "user") ])
      && is_error
           (gate [ ("type", J.Number "1"); ("role", J.String "user") ]) );
    ( "web search action other and missing tag control",
      is_ok
        (gate
           (set_field web_search_fields "action"
              (obj [ ("type", J.String "future_action") ])))
      && is_error
           (gate (set_field web_search_fields "action" (obj [])))
      && is_error
           (gate
              (set_field web_search_fields "action"
                 (obj
                    [
                      ("type", J.String "search");
                      ("queries", J.Array [ J.Number "1" ]);
                    ])))
      && is_ok (gate [ ("type", J.String "web_search_call") ]) );
    ( "response item upstream defaults control",
      is_ok (gate message_fields)
      && is_ok (gate (without function_output_fields "call_id"))
      && is_ok (gate function_call_fields)
      && is_ok (gate reasoning_fields)
      && is_ok
           (gate
              (set_field compaction_fields "type"
                 (J.String "compaction_summary")))
      && is_ok (gate [ ("type", J.String "context_compaction") ])
      && is_ok (gate [ ("type", J.String "compaction_trigger") ]) );
    ( "forged call identity and payload shapes are strict",
      is_error
        (gate (set_field function_call_fields "arguments" (obj [])))
      && is_error
           (gate (set_field function_output_fields "output" (obj [])))
      && is_error
           (gate
              (function_call_fields
              @ [ ("id", obj [ ("id", J.String "fc-1") ]) ]))
      && is_error (gate (without function_call_fields "call_id"))
      && is_error (gate (without custom_output_fields "call_id"))
      && is_error
           (gate (set_field custom_call_fields "input" (J.Array []))) );
    ( "response item gate subpath triggers strict path",
      is_error (gate (without reasoning_fields "encrypted_content"))
      && is_ok (gate message_fields)
      && is_ok (gate agent_fields)
      && is_ok (gate local_shell_fields)
      && is_ok (gate function_call_fields)
      && is_ok (gate function_output_fields)
      && is_ok (gate configuration_fields)
      && List.length wiring_registry = 13 );
  ]

let check_count = List.length checks
