(* Protocol round 68: adversarial negative probes over the
   dynamic-tool wire (protocol/src/dynamic_tools.rs
   DynamicToolSpec / DynamicToolFunctionSpec /
   DynamicToolNamespaceSpec / DynamicToolNamespaceTool /
   DynamicToolResponse / DynamicToolCallResult /
   DynamicToolCallOutputContentItem, plus
   normalize_dynamic_tool_specs / group_dynamic_tools_by_namespace
   / deserialize_dynamic_tool_specs). Primary occurrence census
   is complete; rounds 54/60/62/64 already closed the
   dynamic_tool_call_response event, the
   dynamic_tool_call_request event, the rollout
   dynamic_tools_updated catalog and the session-meta
   dynamic_tools shape. This round covers what those left: the
   untagged DynamicToolCallResult a client replies with (whose
   decoder was total: malformed content items were dropped,
   a missing / wrong-typed success was defaulted false, and a
   structured payload shadowed the error arm) and the
   normalize path a forged catalog could use to smuggle tool
   provenance (legacy flat specs fabricated identity, a
   wrong-typed namespace silently un-namespaced the tool, a
   non-string type tag was read as legacy, non-object entries
   became empty functions). Each probe is a wire that
   necessarily violates an upstream serde constraint and
   asserts interception on the main path
   (Payloads.dynamic_tool_call_result_of_json,
   Proto.normalize_dynamic_tool_specs,
   Proto.dynamic_tool_spec_of_json_result,
   Proto.session_meta_of_json) or the gate sub-path, never a
   fail-open default. Controls pin upstream semantics:
   untagged variants are tried in declaration order and a
   malformed earlier arm falls through to a matching later
   arm, unknown extra / duplicate unknown fields are ignored,
   Option fields (outputSchema, legacy namespace /
   deferLoading / exposeToContext) accept absent or null,
   deferLoading carries a serde default, legacy grouping is
   first-seen order with deferLoading defaulting to
   not exposeToContext, and normalize reads serde_json::Value
   upstream so duplicate keys collapse last-spelling-wins
   (not a duplicate-field error). ococ overlap registered
   only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Payloads = Codex_event_payloads

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* op result, session-meta normalize *)
  | Gate_connected_round68

let wiring_registry =
  [
    ("dynamic_tool_call_result_of_json", Reached_inside_protocol);
    ("normalize_dynamic_tool_specs", Reached_inside_protocol);
    ("dynamic_tool_spec_of_json_result", Reached_inside_protocol);
    ("session_meta dynamic_tools", Reached_inside_protocol);
    ("dynamic_tool_gate", Gate_connected_round68);
  ]

(* Gate sub-path: a dynamic-tool result off the wire is only
   honoured when it parses strictly. *)
let dynamic_tool_gate json = Payloads.dynamic_tool_call_result_of_json json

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

let text_item = obj [ ("type", str "inputText"); ("text", str "done") ]

let content_fields =
  [ ("contentItems", J.Array [ text_item ]); ("success", J.Bool true) ]

let structured_fields =
  [
    ("structuredContent", obj [ ("answer", num 42) ]); ("success", J.Bool true);
  ]

let error_fields = [ ("errorMessage", str "boom") ]

let result fields = Payloads.dynamic_tool_call_result_of_json (obj fields)

let is_error_arm fields =
  match result fields with
  | Ok (Payloads.Dyn_result_error { error_message }) -> error_message = "boom"
  | _ -> false

let function_fields =
  [
    ("type", str "function");
    ("name", str "lookup");
    ("description", str "look up");
    ("inputSchema", obj [ ("type", str "object") ]);
    ("outputSchema", J.Null);
  ]

let legacy_fields =
  [
    ("namespace", str "legacy_app");
    ("name", str "lookup_ticket");
    ("description", str "Look up a ticket");
    ("inputSchema", obj [ ("type", str "object") ]);
    ("exposeToContext", J.Bool false);
  ]

let namespace_fields =
  [
    ("type", str "namespace");
    ("name", str "tools");
    ("description", str "group");
    ("tools", J.Array [ obj function_fields ]);
  ]

let normalize values = Proto.normalize_dynamic_tool_specs values
let spec fields = Proto.dynamic_tool_spec_of_json_result (obj fields)

let meta_fields =
  [
    ("session_id", str "sess-1");
    ("id", str "thread-1");
    ("timestamp", str "2026-01-01T00:00:00Z");
    ("cwd", str "/tmp");
    ("originator", str "codex");
    ("cli_version", str "0.0.0");
    ("source", str "cli");
    ("model_provider", str "openai");
    ( "base_instructions",
      obj
        [
          ("text", str "be helpful");
          ("provenance", obj [ ("type", str "custom") ]);
        ] );
  ]

let checks =
  [
    ( "result_content_items_malformed_not_dropped",
      is_error
        (result
           (set_field content_fields "contentItems"
              (J.Array [ obj [ ("type", str "inputVideo") ] ])))
      && is_error
           (result
              (set_field content_fields "contentItems"
                 (J.Array [ obj [ ("type", str "inputText") ] ])))
      && is_error
           (result
              (set_field content_fields "contentItems"
                 (J.Array
                    [ obj [ ("type", str "inputText"); ("text", num 1) ] ])))
      && is_error
           (result (set_field content_fields "contentItems" (str "done")))
      && is_error (result (set_field content_fields "contentItems" J.Null))
      && is_ok (result content_fields) );
    ( "result_content_success_not_defaulted",
      is_error (result (without content_fields "success"))
      && is_error (result (set_field content_fields "success" (str "true")))
      && is_error (result (set_field content_fields "success" J.Null))
      && is_error (result (set_field content_fields "success" (num 1))) );
    ( "result_structured_success_not_defaulted",
      is_error (result (without structured_fields "success"))
      && is_error (result (set_field structured_fields "success" (str "true")))
      && is_error (result (set_field structured_fields "success" J.Null))
      && (match
            result (set_field structured_fields "structuredContent" J.Null)
          with
          | Ok
              (Payloads.Dyn_result_structured_content
                 { structured_content = J.Null; success = true }) ->
              true
          | _ -> false) );
    ( "result_untagged_fallthrough_to_error_arm",
      is_error_arm (structured_fields |> fun f -> without f "success" |> fun f -> f @ error_fields)
      && is_error_arm
           [ ("contentItems", str "done"); ("errorMessage", str "boom") ]
      && is_error_arm
           (set_field content_fields "contentItems"
              (J.Array [ obj [ ("type", str "inputVideo") ] ])
            @ error_fields)
      && is_error_arm (content_fields |> fun f -> without f "success" |> fun f -> f @ error_fields) );
    ( "result_untagged_first_variant_wins",
      (match
         result
           (content_fields
            @ [ ("structuredContent", obj [ ("answer", num 42) ]) ])
       with
       | Ok (Payloads.Dyn_result_content_items r) ->
           r.Payloads.dtr_success
           && List.length r.Payloads.dtr_content_items = 1
       | _ -> false)
      && (match result (structured_fields @ error_fields) with
          | Ok (Payloads.Dyn_result_structured_content { success = true; _ }) ->
              true
          | _ -> false)
      && (match result (content_fields @ error_fields) with
          | Ok (Payloads.Dyn_result_content_items _) -> true
          | _ -> false) );
    ( "result_duplicate_known_not_first_spelling",
      is_error (result (dup content_fields "contentItems" (J.Array [])))
      && is_error (result (dup content_fields "success" (J.Bool false)))
      && is_error
           (result (dup structured_fields "structuredContent" (obj [])))
      && is_error (result (dup error_fields "errorMessage" (str "other")))
      && is_error_arm (dup error_fields "future" (str "x") |> fun f -> f @ [ ("future", str "y") ])
      && is_error_arm
           (error_fields @ [ ("success", J.Bool true); ("success", J.Bool false) ])
    );
    ( "result_non_object_and_empty_not_fabricated",
      is_error (Payloads.dynamic_tool_call_result_of_json J.Null)
      && is_error (Payloads.dynamic_tool_call_result_of_json (str "done"))
      && is_error (Payloads.dynamic_tool_call_result_of_json (J.Array []))
      && is_error (result [])
      && is_error (result [ ("success", J.Bool true) ])
      && is_error (result [ ("errorMessage", num 1) ])
      && is_error (result [ ("errorMessage", J.Null) ]) );
    ( "result_controls_all_variants",
      (match
         result
           (set_field content_fields "contentItems"
              (J.Array
                 [
                   text_item;
                   obj
                     [
                       ("type", str "inputImage");
                       ("imageUrl", str "data:image/png;base64,AA==");
                     ];
                   obj
                     [
                       ("type", str "inputAudio");
                       ("audioUrl", str "data:audio/wav;base64,AA==");
                     ];
                 ]))
       with
       | Ok (Payloads.Dyn_result_content_items r) ->
           List.length r.Payloads.dtr_content_items = 3
       | _ -> false)
      && is_ok (result structured_fields)
      && is_error_arm error_fields
      && is_error_arm (error_fields @ [ ("future", num 1) ])
      && is_ok (result (content_fields @ [ ("future", num 1) ])) );
    ( "result_output_item_strict_inside_content",
      is_error
        (result
           (set_field content_fields "contentItems"
              (J.Array
                 [
                   obj
                     [
                       ("type", str "inputText"); ("type", str "inputImage");
                       ("text", str "done"); ("imageUrl", str "x");
                     ];
                 ])))
      && is_error
           (result
              (set_field content_fields "contentItems"
                 (J.Array
                    [
                      obj
                        [
                          ("type", str "inputText"); ("text", str "a");
                          ("text", str "b");
                        ];
                    ])))
      && is_error
           (result
              (set_field content_fields "contentItems"
                 (J.Array [ obj [ ("type", num 1); ("text", str "done") ] ])))
      && is_error
           (result
              (set_field content_fields "contentItems"
                 (J.Array [ obj [ ("text", str "done") ] ])))
      && is_error
           (result
              (set_field content_fields "contentItems"
                 (J.Array [ obj [ ("type", str "inputImage") ] ])))
      && is_ok
           (result
              (set_field content_fields "contentItems"
                 (J.Array
                    [
                      obj
                        [
                          ("type", str "inputText"); ("text", str "done");
                          ("imageUrl", str "ignored"); ("future", num 1);
                        ];
                    ]))) );
    ( "normalize_legacy_identity_not_fabricated",
      is_error (normalize [ obj (without legacy_fields "name") ])
      && is_error (normalize [ obj (without legacy_fields "description") ])
      && is_error (normalize [ obj (without legacy_fields "inputSchema") ])
      && is_error
           (normalize [ obj (set_field legacy_fields "name" (num 1)) ])
      && is_error
           (normalize [ obj (set_field legacy_fields "description" J.Null) ])
    );
    ( "normalize_legacy_option_wrong_type_not_cleared",
      is_error (normalize [ obj (set_field legacy_fields "namespace" (num 1)) ])
      && is_error
           (normalize [ obj (set_field legacy_fields "namespace" (J.Bool true)) ])
      && is_error
           (normalize
              [ obj (legacy_fields @ [ ("deferLoading", str "true") ]) ])
      && is_error
           (normalize
              [ obj (set_field legacy_fields "exposeToContext" (num 1)) ]) );
    ( "normalize_legacy_controls_defaults_and_grouping",
      (match
         normalize
           [
             obj legacy_fields;
             obj
               [
                 ("namespace", str "legacy_app");
                 ("name", str "update_ticket");
                 ("description", str "Update a ticket");
                 ("inputSchema", obj [ ("type", str "object") ]);
                 ("deferLoading", J.Bool false);
                 ("exposeToContext", J.Bool false);
               ];
           ]
       with
       | Ok
           [
             Proto.Dynamic_namespace
               { name = "legacy_app"; description = ""; tools = [ a; b ] };
           ] ->
           a.Proto.name = "lookup_ticket" && a.Proto.defer_loading
           && b.Proto.name = "update_ticket" && not b.Proto.defer_loading
           && a.Proto.output_schema = None
       | _ -> false)
      && (match
            normalize
              [
                obj
                  (set_field legacy_fields "namespace" J.Null
                   |> fun f -> without f "exposeToContext");
              ]
          with
          | Ok [ Proto.Dynamic_function f ] ->
              f.Proto.name = "lookup_ticket" && not f.Proto.defer_loading
          | _ -> false)
      && is_ok
           (normalize
              [
                obj
                  (legacy_fields
                   @ [
                       ("deferLoading", J.Null); ("outputSchema", obj []);
                     ]);
              ]) );
    ( "normalize_type_non_string_not_legacy",
      is_error (normalize [ obj (set_field function_fields "type" (num 1)) ])
      && is_error (normalize [ obj (set_field function_fields "type" J.Null) ])
      && is_error
           (normalize [ obj (set_field function_fields "type" (J.Bool true)) ])
      && is_error
           (normalize
              [
                obj
                  (set_field function_fields "type" (num 1)
                   @ [ ("namespace", str "legacy_app") ]);
              ]) );
    ( "normalize_mixed_format_not_smuggled",
      is_error (normalize [ obj function_fields; obj legacy_fields ])
      && is_error (normalize [ obj legacy_fields; obj function_fields ])
      && is_error
           (normalize
              [
                obj
                  (set_field namespace_fields "tools"
                     (J.Array [ obj (without function_fields "type") ]));
              ])
      && is_error
           (normalize [ obj (function_fields @ [ ("namespace", str "x") ]) ])
      && is_error
           (normalize
              [ obj (function_fields @ [ ("exposeToContext", J.Bool true) ]) ])
      && is_ok (normalize [ obj namespace_fields ])
      && is_ok (normalize [ obj legacy_fields ]) );
    ( "normalize_non_object_entry_not_fabricated",
      is_error (normalize [ str "lookup" ])
      && is_error (normalize [ J.Null ])
      && is_error (normalize [ J.Array [] ])
      && is_error (normalize [ num 1 ])
      && is_error (normalize [ obj function_fields; str "lookup" ])
      && (match normalize [] with Ok [] -> true | _ -> false) );
    ( "normalize_duplicate_keys_last_wins_value",
      (match
         normalize [ obj (dup legacy_fields "name" (str "renamed")) ]
       with
       | Ok [ Proto.Dynamic_namespace { tools = [ f ]; _ } ] ->
           f.Proto.name = "renamed"
       | _ -> false)
      && (match
            normalize [ obj (dup function_fields "name" (str "renamed")) ]
          with
          | Ok [ Proto.Dynamic_function f ] -> f.Proto.name = "renamed"
          | _ -> false)
      && (match
            normalize
              [
                obj
                  (function_fields
                   @ [ ("type", str "namespace"); ("tools", J.Array []) ]);
              ]
          with
          | Ok [ Proto.Dynamic_namespace { name = "lookup"; tools = []; _ } ] ->
              true
          | _ -> false) );
    ( "normalize_canonical_function_strict",
      is_error (normalize [ obj (without function_fields "name") ])
      && is_error (normalize [ obj (without function_fields "description") ])
      && is_error (normalize [ obj (without function_fields "inputSchema") ])
      && is_error
           (normalize
              [ obj (function_fields @ [ ("deferLoading", str "true") ]) ])
      && is_error
           (normalize [ obj (function_fields @ [ ("deferLoading", J.Null) ]) ])
      && is_ok (normalize [ obj (without function_fields "outputSchema") ])
      && is_ok
           (normalize
              [ obj (function_fields @ [ ("deferLoading", J.Bool true) ]) ]) );
    ( "normalize_canonical_namespace_strict",
      is_error (normalize [ obj (without namespace_fields "tools") ])
      && is_error
           (normalize
              [ obj (set_field namespace_fields "tools" (str "lookup")) ])
      && is_error
           (normalize
              [
                obj
                  (set_field namespace_fields "tools"
                     (J.Array [ obj namespace_fields ]));
              ])
      && is_error
           (normalize
              [
                obj
                  (set_field namespace_fields "tools"
                     (J.Array [ obj (without function_fields "name") ]));
              ])
      && is_error (normalize [ obj (without namespace_fields "description") ])
      && is_ok
           (normalize
              [ obj (set_field namespace_fields "tools" (J.Array [])) ]) );
    ( "normalize_group_order_first_seen_interleaved",
      (match
         normalize
           [
             obj legacy_fields;
             obj
               (set_field legacy_fields "namespace" J.Null
                |> fun f -> set_field f "name" (str "flat_tool"));
             obj
               (set_field legacy_fields "namespace" (str "other_app")
                |> fun f -> set_field f "name" (str "other_tool"));
             obj (set_field legacy_fields "name" (str "second_ticket"));
           ]
       with
       | Ok
           [
             Proto.Dynamic_namespace
               {
                 name = "legacy_app";
                 tools = [ a; b ];
                 _;
               };
             Proto.Dynamic_function flat;
             Proto.Dynamic_namespace { name = "other_app"; tools = [ _ ]; _ };
           ] ->
           a.Proto.name = "lookup_ticket" && b.Proto.name = "second_ticket"
           && flat.Proto.name = "flat_tool"
       | _ -> false) );
    ( "session_meta_dynamic_tools_legacy_strict_main_path",
      is_error
        (Proto.session_meta_of_json
           (obj
              (meta_fields
               @ [
                   ( "dynamic_tools",
                     J.Array [ obj (without legacy_fields "name") ] );
                 ])))
      && is_error
           (Proto.session_meta_of_json
              (obj
                 (meta_fields
                  @ [
                      ( "dynamic_tools",
                        J.Array
                          [
                            obj
                              (set_field legacy_fields "namespace" (num 1));
                          ] );
                    ])))
      && is_ok
           (Proto.session_meta_of_json
              (obj
                 (meta_fields
                  @ [ ("dynamic_tools", J.Array [ obj legacy_fields ]) ])))
      && is_ok
           (Proto.session_meta_of_json
              (obj (meta_fields @ [ ("dynamic_tools", J.Null) ]))) );
    ( "spec_result_duplicate_tag_and_fields",
      is_error (spec (dup function_fields "type" (str "function")))
      && is_error (spec (dup function_fields "name" (str "forged")))
      && is_error (spec (dup namespace_fields "tools" (J.Array [])))
      && is_error
           (spec
              (set_field namespace_fields "tools"
                 (J.Array [ obj (dup function_fields "name" (str "forged")) ])))
      && is_ok (spec function_fields) );
    ( "spec_result_controls_option_defaults",
      is_ok (spec (without function_fields "outputSchema"))
      && is_ok (spec function_fields)
      && is_ok
           (spec
              (set_field function_fields "outputSchema"
                 (obj [ ("type", str "object") ])))
      && is_error (spec (function_fields @ [ ("deferLoading", J.Null) ]))
      && is_ok (spec (dup function_fields "future" (str "x")))
      && is_ok (spec namespace_fields) );
    ( "spec_unknown_variant_not_degraded",
      is_error (spec (set_field function_fields "type" (str "functoin")))
      && is_error (spec (set_field function_fields "type" (str "Function")))
      && is_error (spec (without function_fields "type"))
      && is_error
           (spec
              (set_field namespace_fields "tools"
                 (J.Array
                    [
                      obj (set_field function_fields "type" (str "namespace"));
                    ]))) );
    ( "normalize_unknown_variant_not_degraded",
      is_error
        (normalize [ obj (set_field function_fields "type" (str "functoin")) ])
      && is_error
           (normalize
              [
                obj
                  (set_field namespace_fields "tools"
                     (J.Array
                        [
                          obj
                            (set_field function_fields "type" (str "tool"));
                        ]));
              ]) );
    ( "dynamic_tool_gate_intercepts_forged_success",
      is_error
        (dynamic_tool_gate
           (obj (set_field content_fields "success" (str "yes"))))
      && is_error
           (dynamic_tool_gate
              (obj (set_field content_fields "contentItems" J.Null)))
      && is_ok (dynamic_tool_gate (obj content_fields)) );
    ( "controls_valid_wire_roundtrip",
      (match result content_fields with
       | Ok r ->
           Payloads.dynamic_tool_call_result_of_json
             (Payloads.dynamic_tool_call_result_to_json r)
           = Ok r
       | Error _ -> false)
      && (match result error_fields with
          | Ok r ->
              Payloads.dynamic_tool_call_result_of_json
                (Payloads.dynamic_tool_call_result_to_json r)
              = Ok r
          | Error _ -> false)
      && (match normalize [ obj legacy_fields ] with
          | Ok [ grouped ] ->
              normalize [ Proto.dynamic_tool_spec_to_json grouped ]
              = Ok [ grouped ]
          | _ -> false) );
  ]

let check_count = List.length checks
