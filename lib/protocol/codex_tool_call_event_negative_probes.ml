(* Protocol round 54 (continued): adversarial negative
   probes over the tool-call lifecycle event wire
   (mcp_startup_update/complete, mcp_tool_call_begin/
   progress/end, web_search_begin/end,
   image_generation_begin/end, exec_command_begin/
   output_delta/end, terminal_interaction,
   view_image_tool_call, dynamic_tool_call_response),
   continuing rounds 48-53 and the round-54 sandbox
   policy probes. Primary occurrence census is complete;
   each probe is a wire that necessarily violates an
   upstream serde constraint (protocol.rs tool-call
   events, mcp.rs CallToolResult, items.rs McpAppUi,
   dynamic_tools.rs, ext/items image_generation.rs) and
   asserts interception on the main path
   (event_msg_of_json, reached from rollout replay) or
   the gate sub-path, never a fail-open default: a
   near-miss exec "declined" must not become completed
   with exit_code 0, a near-miss mcp startup "failed"
   must not become starting, an isError result must not
   read as success, a malformed parsed_cmd / failed /
   content_items element must not be silently dropped.
   Controls pin the upstream defaults that do exist
   (mcp turn_id, exec source/started_at_ms/
   aggregated_output, web-search serde(other) action,
   image_metadata DefaultOnError, required-but-nullable
   arguments/error/revised_prompt) so strictness does
   not overshoot. Registered divergence, not probed:
   exec cwd / view-image path are PathUri upstream but
   plain strings in this tree's internal fixtures, and
   CallToolResult structuredContent/isError/_meta are
   camelCase upstream while internal fixtures also use
   the snake spellings, so both spellings are validated
   (wrong types and dual spellings are errors).
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Payloads = Codex_event_payloads

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round54

let wiring_registry =
  [
    ("mcp_startup_update_event_of_json_result", Reached_inside_protocol);
    ("mcp_startup_complete_event_of_json_result", Reached_inside_protocol);
    ("mcp_tool_call_begin_event_of_json_result", Reached_inside_protocol);
    ("mcp_tool_call_progress_event_of_json_result", Reached_inside_protocol);
    ("mcp_tool_call_end_event_of_json_result", Reached_inside_protocol);
    ("web_search_begin_event_of_json_result", Reached_inside_protocol);
    ("web_search_end_event_of_json_result", Reached_inside_protocol);
    ("image_generation_begin_event_of_json_result", Reached_inside_protocol);
    ("image_generation_end_event_of_json_result", Reached_inside_protocol);
    ("exec_command_begin_event_of_json_result", Reached_inside_protocol);
    ("exec_command_output_delta_event_of_json_result", Reached_inside_protocol);
    ("terminal_interaction_event_of_json_result", Reached_inside_protocol);
    ("exec_command_end_event_of_json_result", Reached_inside_protocol);
    ("view_image_tool_call_event_of_json_result", Reached_inside_protocol);
    ("dynamic_tool_call_response_event_of_json_result", Reached_inside_protocol);
    ("tool_call_event_gate", Gate_connected_round54);
  ]

(* Gate sub-path: a tool-call event off the wire is only
   honoured when it parses strictly end to end. *)
let tool_call_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let replace_field fields key value =
  obj (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)

let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = tool_call_event_gate (event tag fields)

let invocation_fields =
  [
    ("server", J.String "docs");
    ("tool", J.String "lookup");
    ("arguments", obj [ ("id", J.String "123") ]);
  ]

let duration = obj [ ("secs", J.Number "0"); ("nanos", J.Number "5000000") ]

let mcp_begin_fields =
  [
    ("call_id", J.String "mcp-1");
    ("invocation", obj invocation_fields);
    ("read_only_hint", J.Bool true);
  ]

let mcp_end_fields =
  mcp_begin_fields
  @ [
      ("duration", duration);
      ( "result",
        obj
          [
            ( "Ok",
              obj
                [
                  ("content", J.Array []);
                  ("isError", J.Bool false);
                ] );
          ] );
    ]

let exec_begin_fields =
  [
    ("call_id", J.String "exec-1");
    ("turn_id", J.String "turn-1");
    ("started_at_ms", J.Number "1000");
    ("command", J.Array [ J.String "ls"; J.String "-la" ]);
    ("cwd", J.String "/work");
    ( "parsed_cmd",
      J.Array
        [ obj [ ("type", J.String "unknown"); ("cmd", J.String "ls -la") ] ] );
    ("source", J.String "agent");
  ]

let exec_end_fields =
  [
    ("call_id", J.String "exec-1");
    ("turn_id", J.String "turn-1");
    ("completed_at_ms", J.Number "2000");
    ("command", J.Array [ J.String "ls" ]);
    ("cwd", J.String "/work");
    ("parsed_cmd", J.Array []);
    ("source", J.String "agent");
    ("aggregated_output", J.String "done");
    ("exit_code", J.Number "0");
    ("duration", duration);
    ("status", J.String "completed");
  ]

let image_end_fields =
  [
    ("call_id", J.String "ig-1");
    ("status", J.String "completed");
    ("revised_prompt", J.String "a square");
    ("result", J.String "Zm9v");
    ("saved_path", J.String "/tmp/ig-1.png");
  ]

let dynamic_fields =
  [
    ("call_id", J.String "dyn-1");
    ("turn_id", J.String "turn-1");
    ("completed_at_ms", J.Number "3000");
    ("tool", J.String "lookup_ticket");
    ("arguments", obj [ ("id", J.String "ABC-123") ]);
    ( "content_items",
      J.Array
        [ obj [ ("type", J.String "inputText"); ("text", J.String "ok") ] ] );
    ("success", J.Bool true);
    ("error", J.Null);
    ("duration", duration);
  ]

let checks =
  [
    ( "mcp startup near-miss state is not starting",
      is_error
        (gate "mcp_startup_update"
           [
             ("server", J.String "docs");
             ("status", obj [ ("state", J.String "readyy") ]);
           ])
      && is_error
           (gate "mcp_startup_update" [ ("server", J.String "docs") ])
      && is_error
           (gate "mcp_startup_update"
              [
                ("server", J.Number "1");
                ("status", obj [ ("state", J.String "ready") ]);
              ]) );
    ( "mcp startup failed keeps error and reason strict",
      is_error
        (gate "mcp_startup_update"
           [
             ("server", J.String "docs");
             ("status", obj [ ("state", J.String "failed") ]);
           ])
      && is_error
           (gate "mcp_startup_update"
              [
                ("server", J.String "docs");
                ( "status",
                  obj
                    [
                      ("state", J.String "failed");
                      ("error", J.String "boom");
                      ("reason", J.String "reauth");
                    ] );
              ])
      && is_error
           (gate "mcp_startup_update"
              [
                ("server", J.String "docs");
                ("status", obj [ ("state", J.String "ready") ]);
                ("duration_ms", J.Number "-1");
              ])
      && is_error
           (gate "mcp_startup_update"
              [
                ("server", J.String "docs");
                ("status", obj [ ("state", J.String "ready") ]);
                ("duration_ms", J.String "5");
              ]) );
    ( "mcp startup complete malformed element is not dropped",
      is_error
        (gate "mcp_startup_complete"
           [
             ("ready", J.Array []);
             ("failed", J.Array [ obj [ ("server", J.String "docs") ] ]);
             ("cancelled", J.Array []);
           ])
      && is_error
           (gate "mcp_startup_complete"
              [
                ("ready", J.Array [ J.String "a"; J.Number "1" ]);
                ("failed", J.Array []);
                ("cancelled", J.Array []);
              ])
      && is_error
           (gate "mcp_startup_complete"
              [ ("ready", J.Array []); ("failed", J.Array []) ]) );
    ( "mcp begin invocation identity is required",
      is_error
        (gate "mcp_tool_call_begin"
           (match
              replace_field mcp_begin_fields "invocation"
                (obj (List.filter (fun (k, _) -> k <> "tool") invocation_fields))
            with
           | J.Object fields -> fields
           | _ -> []))
      && is_error
           (tool_call_event_gate
              (event "mcp_tool_call_begin"
                 [
                   ("call_id", J.String "mcp-1");
                   ( "invocation",
                     (* unit-test round 14: arguments is
                        Option<Value>, missing-as-None under
                        serde Option semantics; identity is
                        server+tool, so a missing server is
                        the forged-identity case *)
                     obj
                       [
                         ("tool", J.String "lookup");
                         ("arguments", J.Null);
                       ] );
                 ]))
      && is_error
           (tool_call_event_gate
              (drop_field
                 (match event "mcp_tool_call_begin" mcp_begin_fields with
                  | J.Object fields -> fields
                  | _ -> [])
                 "call_id")) );
    ( "mcp begin hint and connector types are strict",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "mcp_tool_call_begin") :: mcp_begin_fields)
              "read_only_hint" (J.String "yes")))
      && is_error
           (gate "mcp_tool_call_begin"
              (mcp_begin_fields @ [ ("connector_id", J.Number "7") ])) );
    ( "mcp begin app ui display mode near-miss is not inline",
      is_error
        (gate "mcp_tool_call_begin"
           (mcp_begin_fields
           @ [
               ( "mcp_app_ui",
                 obj
                   [
                     ("resourceUri", J.String "ui://widget");
                     ("preferredModelDisplayMode", J.String "full-screen");
                   ] );
             ]))
      && is_error
           (gate "mcp_tool_call_begin"
              (mcp_begin_fields
              @ [
                  ( "mcp_app_ui",
                    obj
                      [ ("preferredModelDisplayMode", J.String "inline") ] );
                ])) );
    ( "mcp progress message and turn are required",
      is_error
        (gate "mcp_tool_call_progress"
           [ ("call_id", J.String "mcp-1"); ("turn_id", J.String "turn-1") ])
      && is_error
           (gate "mcp_tool_call_progress"
              [
                ("call_id", J.String "mcp-1");
                ("message", J.String "working");
              ]) );
    ( "mcp end isError true is not success",
      (match
         gate "mcp_tool_call_end"
           (match
              replace_field mcp_end_fields "result"
                (obj
                   [
                     ( "Ok",
                       obj
                         [
                           ("content", J.Array []);
                           ("isError", J.Bool true);
                         ] );
                   ])
            with
           | J.Object fields -> fields
           | _ -> [])
       with
      | Ok (Proto.McpToolCallEnd_event e) ->
          not (Payloads.mcp_tool_call_result_is_success e.result)
      | _ -> false)
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "mcp_tool_call_end") :: mcp_end_fields)
                 "result"
                 (obj
                    [
                      ( "Ok",
                        obj
                          [
                            ("content", J.Array []);
                            ("isError", J.String "yes");
                          ] );
                    ])))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "mcp_tool_call_end") :: mcp_end_fields)
                 "result"
                 (obj [ ("Ok", obj [ ("isError", J.Bool false) ]) ]))) );
    ( "mcp end malformed result is not fabricated err",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "mcp_tool_call_end") :: mcp_end_fields)
              "result" (obj [ ("Err", J.Number "1") ])))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "mcp_tool_call_end") :: mcp_end_fields)
                 "result"
                 (obj
                    [
                      ("Ok", obj [ ("content", J.Array []) ]);
                      ("Err", J.String "boom");
                    ])))
      && is_error
           (tool_call_event_gate
              (drop_field
                 (("type", J.String "mcp_tool_call_end") :: mcp_end_fields)
                 "result")) );
    ( "mcp end malformed duration is not zero",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "mcp_tool_call_end") :: mcp_end_fields)
              "duration"
              (obj [ ("secs", J.Number "-1"); ("nanos", J.Number "0") ])))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "mcp_tool_call_end") :: mcp_end_fields)
                 "duration" (obj [ ("secs", J.Number "0") ]))) );
    ( "web search identity query action are required",
      is_error (gate "web_search_begin" [])
      && is_error
           (gate "web_search_end"
              [
                ("call_id", J.String "ws-1");
                ("action", obj [ ("type", J.String "search") ]);
              ])
      && is_error
           (gate "web_search_end"
              [ ("call_id", J.String "ws-1"); ("query", J.String "q") ]) );
    ( "web search action and results types are strict",
      is_error
        (gate "web_search_end"
           [
             ("call_id", J.String "ws-1");
             ("query", J.String "q");
             ( "action",
               obj
                 [
                   ("type", J.String "search");
                   ("queries", J.Array [ J.String "a"; J.Number "1" ]);
                 ] );
           ])
      && is_error
           (gate "web_search_end"
              [
                ("call_id", J.String "ws-1");
                ("query", J.String "q");
                ("action", obj [ ("type", J.String "search") ]);
                ("results", J.String "none");
              ]) );
    ( "web search unknown action tag is other control",
      match
        gate "web_search_end"
          [
            ("call_id", J.String "ws-1");
            ("query", J.String "q");
            ("action", obj [ ("type", J.String "future_action") ]);
          ]
      with
      | Ok (Proto.WebSearchEnd_event e) -> e.action = Codex_models.Web_other
      | _ -> false );
    ( "image generation identity and status are required",
      is_error (gate "image_generation_begin" [])
      && is_error
           (tool_call_event_gate
              (drop_field
                 (("type", J.String "image_generation_end") :: image_end_fields)
                 "status"))
      && is_error
           (tool_call_event_gate
              (drop_field
                 (("type", J.String "image_generation_end") :: image_end_fields)
                 "call_id")) );
    ( "image generation missing ref is not inline empty",
      is_error
        (tool_call_event_gate
           (drop_field
              (("type", J.String "image_generation_end") :: image_end_fields)
              "result"))
      && is_error
           (gate "image_generation_end"
              (List.filter (fun (k, _) -> k <> "result") image_end_fields
              @ [ ("fileId", J.Number "1") ])) );
    ( "image generation failure near-miss is not none",
      is_error
        (gate "image_generation_end"
           (image_end_fields
           @ [
               ( "failure",
                 obj
                   [
                     ("type", J.String "usageLimitExceededd");
                     ("limitId", J.String "image_gen");
                     ("resetsAt", J.Null);
                   ] );
             ]))
      && is_error
           (gate "image_generation_end"
              (image_end_fields
              @ [
                  ( "failure",
                    obj
                      [
                        ("type", J.String "usageLimitExceeded");
                        ("resetsAt", J.Null);
                      ] );
                ]))
      && is_error
           (gate "image_generation_end"
              (image_end_fields
              @ [
                  ( "failure",
                    obj
                      [
                        ("type", J.String "usageLimitExceeded");
                        ("limitId", J.String "image_gen");
                        ("resetsAt", J.String "soon");
                      ] );
                ])) );
    ( "image generation saved path and prompt are strict",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "image_generation_end") :: image_end_fields)
              "saved_path" (J.String "relative/ig.png")))
      && is_error
           (gate "image_generation_end"
              (image_end_fields
              @ [ ("transparent_background", J.String "yes") ]))
      && is_error
           (tool_call_event_gate
              (drop_field
                 (("type", J.String "image_generation_end") :: image_end_fields)
                 "revised_prompt"))
      && is_ok
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "image_generation_end") :: image_end_fields)
                 "revised_prompt" J.Null)) );
    ( "image generation input element is not dropped",
      is_error
        (gate "image_generation_end"
           (image_end_fields
           @ [
               ( "input_images",
                 J.Array [ obj [ ("path", J.String "/tmp/ref.png") ] ] );
             ])) );
    ( "image generation metadata default on error control",
      is_ok
        (gate "image_generation_end"
           (image_end_fields @ [ ("image_metadata", J.String "junk") ])) );
    ( "exec begin command elements are strict",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "exec_command_begin") :: exec_begin_fields)
              "command" (J.Array [ J.String "ls"; J.Number "1" ])))
      && is_error
           (tool_call_event_gate
              (drop_field
                 (("type", J.String "exec_command_begin") :: exec_begin_fields)
                 "command")) );
    ( "exec begin parsed cmd and source are strict",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "exec_command_begin") :: exec_begin_fields)
              "parsed_cmd"
              (J.Array [ obj [ ("type", J.String "read") ] ])))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "exec_command_begin") :: exec_begin_fields)
                 "source" (J.String "user_shelll"))) );
    ( "exec begin defaults control and started type strict",
      is_ok
        (gate "exec_command_begin"
           (List.filter
              (fun (k, _) -> k <> "source" && k <> "started_at_ms")
              exec_begin_fields))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "exec_command_begin") :: exec_begin_fields)
                 "started_at_ms" (J.String "now"))) );
    ( "exec output delta stream and chunk are strict",
      is_error
        (gate "exec_command_output_delta"
           [
             ("call_id", J.String "exec-1");
             ("stream", J.String "std_err");
             ("chunk", J.String "aGk=");
           ])
      && is_error
           (gate "exec_command_output_delta"
              [
                ("call_id", J.String "exec-1");
                ("stream", J.String "stderr");
                ("chunk", J.String "!!!not-base64!!!");
              ])
      && is_error
           (gate "exec_command_output_delta"
              [
                ("call_id", J.String "exec-1");
                ("stream", J.String "stdout");
              ]) );
    ( "terminal interaction stdin and process are required",
      is_error
        (gate "terminal_interaction"
           [ ("call_id", J.String "exec-1"); ("process_id", J.String "pid-1") ])
      && is_error
           (gate "terminal_interaction"
              [ ("call_id", J.String "exec-1"); ("stdin", J.String "y\n") ]) );
    ( "exec end status near-miss is not completed",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "exec_command_end") :: exec_end_fields)
              "status" (J.String "decline")))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "exec_command_end") :: exec_end_fields)
                 "status" (J.String "failure")))
      && is_error
           (tool_call_event_gate
              (drop_field
                 (("type", J.String "exec_command_end") :: exec_end_fields)
                 "status")) );
    ( "exec end exit code is not fabricated zero",
      is_error
        (tool_call_event_gate
           (drop_field
              (("type", J.String "exec_command_end") :: exec_end_fields)
              "exit_code"))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "exec_command_end") :: exec_end_fields)
                 "exit_code" (J.String "1")))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "exec_command_end") :: exec_end_fields)
                 "exit_code" (J.Number "1.5"))) );
    ( "exec end duration and output types are strict",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "exec_command_end") :: exec_end_fields)
              "duration" (J.String "fast")))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "exec_command_end") :: exec_end_fields)
                 "aggregated_output" (J.Number "1")))
      && is_ok
           (gate "exec_command_end"
              (List.filter
                 (fun (k, _) -> k <> "aggregated_output")
                 exec_end_fields)) );
    ( "view image path is required",
      is_error (gate "view_image_tool_call" [ ("call_id", J.String "vi-1") ])
      && is_error
           (gate "view_image_tool_call"
              [ ("call_id", J.String "vi-1"); ("path", J.Number "1") ]) );
    ( "dynamic response success is not fabricated",
      is_error
        (tool_call_event_gate
           (drop_field
              (("type", J.String "dynamic_tool_call_response") :: dynamic_fields)
              "success"))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "dynamic_tool_call_response")
                 :: dynamic_fields)
                 "success" (J.String "yes"))) );
    ( "dynamic response content element is not dropped",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "dynamic_tool_call_response") :: dynamic_fields)
              "content_items"
              (J.Array [ obj [ ("type", J.String "inputTextt") ] ])))
      && is_error
           (tool_call_event_gate
              (replace_field
                 (("type", J.String "dynamic_tool_call_response")
                 :: dynamic_fields)
                 "content_items"
                 (J.Array [ obj [ ("type", J.String "inputText") ] ]))) );
    ( "dynamic response error and arguments are required nullable",
      is_error
        (tool_call_event_gate
           (drop_field
              (("type", J.String "dynamic_tool_call_response") :: dynamic_fields)
              "error"))
      && is_error
           (tool_call_event_gate
              (drop_field
                 (("type", J.String "dynamic_tool_call_response")
                 :: dynamic_fields)
                 "arguments"))
      && is_ok (gate "dynamic_tool_call_response" dynamic_fields) );
    ( "tool call duplicate known field is rejected",
      is_error
        (gate "exec_command_end"
           (exec_end_fields @ [ ("status", J.String "declined") ]))
      && is_error
           (gate "mcp_tool_call_end"
              (mcp_end_fields
              @ [ ("result", obj [ ("Err", J.String "boom") ]) ])) );
    ( "tool call upstream defaults control",
      is_ok (gate "mcp_tool_call_begin" mcp_begin_fields)
      && is_ok
           (gate "mcp_startup_update"
              [
                ("server", J.String "docs");
                ("status", obj [ ("state", J.String "starting") ]);
              ])
      && is_ok
           (gate "dynamic_tool_call_response"
              (List.filter (fun (k, _) -> k <> "completed_at_ms") dynamic_fields))
      && is_ok
           (gate "mcp_tool_call_end"
              (match
                 replace_field mcp_end_fields "invocation"
                   (obj
                      [
                        ("server", J.String "docs");
                        ("tool", J.String "lookup");
                        ("arguments", J.Null);
                      ])
               with
              | J.Object fields -> fields
              | _ -> [])) );
    ( "tool call gate subpath triggers strict path",
      is_error
        (tool_call_event_gate
           (replace_field
              (("type", J.String "exec_command_end") :: exec_end_fields)
              "status" (J.String "decline")))
      && is_ok (gate "exec_command_end" exec_end_fields)
      && List.length wiring_registry = 16 );
  ]

let check_count = List.length checks
