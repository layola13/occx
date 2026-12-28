(* Protocol round 73: adversarial negative probes over the
   TurnItem message-arm wire (items.rs TurnItem internally
   tagged by type: UserMessageItem, FunctionCallOutputItem,
   HookPromptItem / HookPromptFragment, AgentMessageItem /
   AgentMessageContent, items/display.rs AgentMessageDisplay
   tree, AnswerAnnotation, BlockReason, PromptWellbeingResult,
   StoredModeration fail-closed decode, AsyncUserInputQuestion
   deny_unknown_fields, MessageFileEnvironment;
   memory_citation.rs MemoryCitation). Primary occurrence
   census is complete; round 57 closed the Plan / Reasoning /
   ImageView / ImageGeneration / review-mode / FileChange /
   McpToolCall / ContextCompaction arms and round 72 the
   Extension arm, leaving these four message arms on total
   decoders that never returned Error. Each probe is a wire
   that necessarily violates an upstream serde constraint
   (or a control pinning an upstream default / fail-closed
   degradation) and asserts interception on the main path
   (Items.turn_item_of_json, reached from item events and
   rollout replay) or the gate sub-path, never a fail-open
   downgrade: a missing id / name / content / output /
   fragments must not be fabricated empty, a wrong-typed
   Option must not clear to None, a near-miss phase /
   delivery / kind enum must not degrade, a malformed
   question / citation / file environment must not be
   dropped, and a forged moderated flag must not read as
   unmoderated. Controls pin upstream semantics: no
   deny_unknown_fields on the item structs (unknown and
   duplicate-unknown fields ignored) except
   AsyncUserInputQuestion which denies them, Option fields
   absent-or-null are None, is_steer is serde(default) bool
   skipped when false, the serde(skip) content_format /
   rendering / fragment metadata provenance fields are
   ignored on input and never emitted, an unreadable
   display instruction fails closed (moderated forced true,
   display dropped) rather than erroring the item, and an
   invalid wellbeing result list is dropped whole without
   clearing the moderation flag. Registered divergence, not
   probed: MessagePhase skill / mention struct variants are
   valid upstream but the occx phase type carries only the
   three unit variants (round 56), so only string near-miss
   / wrong-type phases are asserted. ococ overlap registered
   only; nothing reused. *)

module J = Codex_json
module Items = Codex_items
module Models = Codex_models
module Payloads = Codex_event_payloads

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* turn_item_of_json arm, rollout replay *)
  | Gate_connected_round73

let wiring_registry =
  [
    ("turn_item_of_json", Reached_inside_protocol);
    ("user_message_item_of_json", Reached_inside_protocol);
    ("function_call_output_item_of_json", Reached_inside_protocol);
    ("hook_prompt_item_of_json", Reached_inside_protocol);
    ("agent_message_item_of_json", Reached_inside_protocol);
    ("agent_message_moderation_of_json", Reached_inside_protocol);
    ("targeted_answer_moderation_of_json", Reached_inside_protocol);
    ("message_item_gate", Gate_connected_round73);
  ]

(* Gate sub-path: a message item off the wire is only
   honoured when it parses strictly end to end. *)
let message_item_gate json = Items.turn_item_of_json json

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

let user_fields =
  [
    ("type", str "UserMessage");
    ("id", str "user-1");
    ("client_id", str "client-1");
    ( "content",
      J.Array [ obj [ ("type", str "text"); ("text", str "hello") ] ] );
  ]

let fco_fields =
  [
    ("type", str "FunctionCallOutput");
    ("id", str "fco-1");
    ("name", str "shell");
    ("namespace", str "tools");
    ("kind", str "toolResult");
    ("is_steer", J.Bool true);
    ("output", str "done");
  ]

let hook_fields =
  [
    ("type", str "HookPrompt");
    ("id", str "hook-1");
    ( "fragments",
      J.Array
        [ obj [ ("text", str "note"); ("hookRunId", str "run-1") ] ] );
  ]

let agent_fields =
  [
    ("type", str "AgentMessage");
    ("id", str "agent-1");
    ( "content",
      J.Array [ obj [ ("type", str "Text"); ("text", str "answer") ] ] );
    ("phase", str "final_answer");
    ("delivery", str "async");
  ]

let item fields = Items.turn_item_of_json (obj fields)

let user_of fields =
  match item fields with Ok (Items.Item_user_message i) -> Some i | _ -> None

let fco_of fields =
  match item fields with
  | Ok (Items.Item_function_call_output i) -> Some i
  | _ -> None

let hook_of fields =
  match item fields with Ok (Items.Item_hook_prompt i) -> Some i | _ -> None

let agent_of fields =
  match item fields with Ok (Items.Item_agent_message i) -> Some i | _ -> None

let moderation_of fields =
  match agent_of fields with Some i -> i.Items.ami_moderation | None -> None

let with_moderation moderation =
  agent_fields @ [ ("moderation", moderation) ]

let show_display_fields =
  [
    ("mode", str "show");
    ("version", num 1);
    ("trustedContacts", str "check");
  ]

let checks =
  [
    ( "user_identity_not_fabricated",
      is_error (item (without user_fields "id"))
      && is_error (item (set_field user_fields "id" (num 1)))
      && is_error (item (set_field user_fields "id" J.Null))
      && is_error (item (dup user_fields "id" (str "user-2")))
      && (match user_of user_fields with
          | Some i -> i.Items.umi_id = "user-1"
          | None -> false) );
    ( "user_content_required_strict",
      is_error (item (without user_fields "content"))
      && is_error (item (set_field user_fields "content" (str "hello")))
      && is_error (item (set_field user_fields "content" (J.Array [ num 1 ])))
      && is_error
           (item
              (set_field user_fields "content"
                 (J.Array [ obj [ ("type", str "text") ] ])))
      && (match user_of user_fields with
          | Some i -> List.length i.Items.umi_content = 1
          | None -> false) );
    ( "user_client_id_option_strict",
      (match user_of (without user_fields "client_id") with
       | Some i -> i.Items.umi_client_id = None
       | None -> false)
      && (match user_of (set_field user_fields "client_id" J.Null) with
          | Some i -> i.Items.umi_client_id = None
          | None -> false)
      && is_error (item (set_field user_fields "client_id" (num 1)))
      && is_error (item (dup user_fields "client_id" J.Null)) );
    ( "user_unknown_ignored_duplicate_tag_rejected",
      is_ok (item (user_fields @ [ ("future", num 1); ("future", num 2) ]))
      && is_error (item (dup user_fields "type" (str "UserMessage")))
      && is_error (item (without user_fields "type"))
      && is_error (Items.turn_item_of_json (J.Array [])) );
    ( "fco_identity_not_fabricated",
      is_error (item (without fco_fields "id"))
      && is_error (item (without fco_fields "name"))
      && is_error (item (set_field fco_fields "name" (num 1)))
      && is_error (item (dup fco_fields "name" (str "other")))
      && (match fco_of fco_fields with
          | Some i -> i.Items.fcoi_name = "shell"
          | None -> false) );
    ( "fco_output_required_strict",
      is_error (item (without fco_fields "output"))
      && is_error (item (set_field fco_fields "output" (num 1)))
      && is_error (item (set_field fco_fields "output" J.Null))
      && is_error
           (item
              (set_field fco_fields "output"
                 (J.Array [ obj [ ("type", str "input_text") ] ])))
      && is_ok
           (item
              (set_field fco_fields "output"
                 (J.Array
                    [
                      obj
                        [ ("type", str "input_text"); ("text", str "done") ];
                    ]))) );
    ( "fco_kind_option_enum_strict",
      (match fco_of (without fco_fields "kind") with
       | Some i -> i.Items.fcoi_kind = None
       | None -> false)
      && (match fco_of (set_field fco_fields "kind" (str "delegation")) with
          | Some i -> i.Items.fcoi_kind = Some Items.Fco_kind_delegation
          | None -> false)
      && is_error (item (set_field fco_fields "kind" (str "tool_result")))
      && is_error (item (set_field fco_fields "kind" (num 1))) );
    ( "fco_is_steer_default_bool_strict",
      (match fco_of (without fco_fields "is_steer") with
       | Some i -> i.Items.fcoi_is_steer = false
       | None -> false)
      && is_error (item (set_field fco_fields "is_steer" J.Null))
      && is_error (item (set_field fco_fields "is_steer" (str "true")))
      && is_error (item (dup fco_fields "is_steer" (J.Bool false)))
      && (match fco_of fco_fields with
          | Some i ->
              J.find "is_steer"
                (Items.turn_item_to_json (Items.Item_function_call_output i))
              = Some (J.Bool true)
          | None -> false)
      && (match fco_of (set_field fco_fields "is_steer" (J.Bool false)) with
          | Some i ->
              J.find "is_steer"
                (Items.turn_item_to_json (Items.Item_function_call_output i))
              = None
          | None -> false) );
    ( "fco_namespace_option_strict",
      (match fco_of (without fco_fields "namespace") with
       | Some i -> i.Items.fcoi_namespace = None
       | None -> false)
      && (match fco_of (set_field fco_fields "namespace" J.Null) with
          | Some i -> i.Items.fcoi_namespace = None
          | None -> false)
      && is_error (item (set_field fco_fields "namespace" (num 1)))
      && is_error (item (dup fco_fields "namespace" J.Null)) );
    ( "hook_identity_fragments_required",
      is_error (item (without hook_fields "id"))
      && is_error (item (without hook_fields "fragments"))
      && is_error (item (set_field hook_fields "fragments" (obj [])))
      && is_error
           (item (set_field hook_fields "fragments" (J.Array [ num 1 ])))
      && (match hook_of hook_fields with
          | Some i -> List.length i.Items.hpi_fragments = 1
          | None -> false) );
    ( "hook_fragment_fields_strict",
      is_error
        (item
           (set_field hook_fields "fragments"
              (J.Array [ obj [ ("hookRunId", str "run-1") ] ])))
      && is_error
           (item
              (set_field hook_fields "fragments"
                 (J.Array [ obj [ ("text", str "note") ] ])))
      && is_error
           (item
              (set_field hook_fields "fragments"
                 (J.Array
                    [
                      obj
                        [ ("text", str "note"); ("hook_run_id", str "run-1") ];
                    ])))
      && is_error
           (item
              (set_field hook_fields "fragments"
                 (J.Array
                    [
                      obj
                        [
                          ("text", str "note");
                          ("hookRunId", str "run-1");
                          ("text", str "other");
                        ];
                    ]))) );
    ( "hook_fragment_metadata_skip_control",
      (match
         hook_of
           (set_field hook_fields "fragments"
              (J.Array
                 [
                   obj
                     [
                       ("text", str "note");
                       ("hookRunId", str "run-1");
                       ("metadata", obj [ ("provenance", str "forged") ]);
                       ("future", num 1);
                     ];
                 ]))
       with
       | Some i ->
           let json =
             Items.turn_item_to_json (Items.Item_hook_prompt i)
           in
           (match J.find "fragments" json with
            | Some (J.Array [ fragment ]) ->
                J.find "metadata" fragment = None
                && J.find "future" fragment = None
                && Items.turn_item_of_json json
                   = Ok (Items.Item_hook_prompt i)
            | _ -> false)
       | None -> false) );
    ( "agent_identity_content_required",
      is_error (item (without agent_fields "id"))
      && is_error (item (set_field agent_fields "id" (num 1)))
      && is_error (item (without agent_fields "content"))
      && is_error (item (set_field agent_fields "content" (str "answer")))
      && is_error (item (dup agent_fields "id" (str "agent-2"))) );
    ( "agent_content_text_strict",
      is_error
        (item
           (set_field agent_fields "content"
              (J.Array [ obj [ ("type", str "Text") ] ])))
      && is_error
           (item
              (set_field agent_fields "content"
                 (J.Array
                    [ obj [ ("type", str "Text"); ("text", num 1) ] ])))
      && is_error
           (item
              (set_field agent_fields "content"
                 (J.Array
                    [ obj [ ("type", str "text"); ("text", str "answer") ] ])))
      && is_error
           (item
              (set_field agent_fields "content"
                 (J.Array
                    [
                      obj
                        [
                          ("type", str "Text");
                          ("text", str "answer");
                          ("text", str "other");
                        ];
                    ])))
      && (match agent_of agent_fields with
          | Some i ->
              i.Items.ami_content
              = [ Items.Agent_content_text { text = "answer" } ]
          | None -> false) );
    ( "agent_phase_option_enum_strict",
      (match agent_of (without agent_fields "phase") with
       | Some i -> i.Items.ami_phase = None
       | None -> false)
      && (match agent_of (set_field agent_fields "phase" J.Null) with
          | Some i -> i.Items.ami_phase = None
          | None -> false)
      && is_error (item (set_field agent_fields "phase" (str "final")))
      && is_error (item (set_field agent_fields "phase" (num 1)))
      && is_error (item (dup agent_fields "phase" J.Null)) );
    ( "agent_delivery_option_enum_strict",
      (match agent_of (without agent_fields "delivery") with
       | Some i -> i.Items.ami_delivery = None
       | None -> false)
      && (match agent_of agent_fields with
          | Some i -> i.Items.ami_delivery = Some Items.Delivery_async
          | None -> false)
      && is_error (item (set_field agent_fields "delivery" (str "sync")))
      && is_error (item (set_field agent_fields "delivery" (num 1))) );
    ( "agent_memory_citation_strict",
      is_error
        (item
           (agent_fields
           @ [ ("memory_citation", obj [ ("rolloutIds", J.Array []) ]) ]))
      && is_error
           (item
              (agent_fields
              @ [
                  ( "memory_citation",
                    obj
                      [
                        ( "entries",
                          J.Array
                            [
                              obj
                                [
                                  ("lineStart", num 1);
                                  ("lineEnd", num 2);
                                  ("note", str "n");
                                ];
                            ] );
                        ("rolloutIds", J.Array []);
                      ] );
                ]))
      && is_error
           (item
              (agent_fields
              @ [
                  ( "memory_citation",
                    obj
                      [
                        ( "entries",
                          J.Array
                            [
                              obj
                                [
                                  ("path", str "MEMORY.md");
                                  ("lineStart", num (-1));
                                  ("lineEnd", num 2);
                                  ("note", str "n");
                                ];
                            ] );
                        ("rolloutIds", J.Array []);
                      ] );
                ]))
      && is_error
           (item
              (agent_fields
              @ [
                  ( "memory_citation",
                    obj
                      [
                        ("entries", J.Array []);
                        ("rolloutIds", J.Array [ num 1 ]);
                      ] );
                ]))
      && is_ok
           (item
              (agent_fields
              @ [
                  ( "memory_citation",
                    obj
                      [
                        ( "entries",
                          J.Array
                            [
                              obj
                                [
                                  ("path", str "MEMORY.md");
                                  ("lineStart", num 1);
                                  ("lineEnd", num 2);
                                  ("note", str "n");
                                ];
                            ] );
                        ("rolloutIds", J.Array [ str "rollout-1" ]);
                      ] );
                ])) );
    ( "agent_questions_deny_unknown_strict",
      is_error
        (item
           (agent_fields
           @ [
               ( "questions",
                 J.Array
                   [ obj [ ("title", str "q"); ("future", num 1) ] ] );
             ]))
      && is_error
           (item
              (agent_fields
              @ [ ("questions", J.Array [ obj [ ("options", J.Array []) ] ]) ]))
      && is_error
           (item
              (agent_fields
              @ [
                  ( "questions",
                    J.Array
                      [
                        obj
                          [
                            ("title", str "q");
                            ("options", J.Array [ str "a"; num 1 ]);
                          ];
                      ] );
                ]))
      && (match
            agent_of
              (agent_fields
              @ [ ("questions", J.Array [ obj [ ("title", str "q") ] ]) ])
          with
          | Some i -> (
              match i.Items.ami_questions with
              | Some [ q ] -> q.Items.auiq_options = None
              | _ -> false)
          | None -> false)
      && is_error (item (agent_fields @ [ ("questions", obj []) ])) );
    ( "agent_file_environment_strict",
      is_error
        (item
           (agent_fields
           @ [
               ( "file_environment",
                 obj [ ("workspaceRoots", J.Array [ str "/repo" ]) ] );
             ]))
      && is_error
           (item
              (agent_fields
              @ [
                  ( "file_environment",
                    obj
                      [
                        ("environmentId", str "env-1");
                        ("cwd", num 1);
                        ("workspaceRoots", J.Array [ str "/repo" ]);
                      ] );
                ]))
      && is_error
           (item
              (agent_fields
              @ [
                  ( "file_environment",
                    obj [ ("environmentId", str "env-1") ] );
                ]))
      && is_error
           (item
              (agent_fields
              @ [
                  ( "file_environment",
                    obj
                      [
                        ("environmentId", str "env-1");
                        ("workspaceRoots", J.Array [ num 1 ]);
                      ] );
                ]))
      && (match
            agent_of
              (agent_fields
              @ [
                  ( "file_environment",
                    obj
                      [
                        ("environmentId", str "env-1");
                        ("workspaceRoots", J.Array [ str "/repo" ]);
                      ] );
                ])
          with
          | Some i -> (
              match i.Items.ami_file_environment with
              | Some e -> e.Items.mfe_cwd = None
              | None -> false)
          | None -> false) );
    ( "moderation_flag_required_bool",
      is_error (item (with_moderation (obj [])))
      && is_error
           (item (with_moderation (obj [ ("moderated", str "true") ])))
      && is_error (item (with_moderation (obj [ ("moderated", num 1) ])))
      && is_error
           (item
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ("moderated", J.Bool true);
                    ])))
      && (match moderation_of (with_moderation (obj [ ("moderated", J.Bool false) ])) with
          | Some m -> m.Items.amm_moderated = false && m.Items.amm_display = None
          | None -> false) );
    ( "moderation_display_fail_closed",
      (match
         moderation_of
           (with_moderation
              (obj
                 [
                   ("moderated", J.Bool false);
                   ( "display",
                     obj
                       [
                         ("mode", str "forged");
                         ("version", num 1);
                       ] );
                 ]))
       with
       | Some m -> m.Items.amm_moderated = true && m.Items.amm_display = None
       | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ("display", str "show");
                    ]))
          with
          | Some m -> m.Items.amm_moderated = true && m.Items.amm_display = None
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj [ ("moderated", J.Bool false); ("display", J.Null) ]))
          with
          | Some m -> m.Items.amm_moderated = false
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ("display", obj show_display_fields);
                    ]))
          with
          | Some m ->
              m.Items.amm_moderated = false && m.Items.amm_display <> None
          | None -> false) );
    ( "display_show_trusted_contacts_annotation_strict",
      (match
         moderation_of
           (with_moderation
              (obj
                 [
                   ("moderated", J.Bool false);
                   ( "display",
                     obj (without show_display_fields "trustedContacts") );
                 ]))
       with
       | Some m -> m.Items.amm_moderated = true && m.Items.amm_display = None
       | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "display",
                        obj
                          (set_field show_display_fields "trustedContacts"
                             (str "skip")) );
                    ]))
          with
          | Some m -> m.Items.amm_moderated = false && m.Items.amm_display <> None
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "display",
                        obj
                          (show_display_fields
                          @ [
                              ( "annotation",
                                obj [ ("kind", str "wellbeingHelpline") ] );
                            ]) );
                    ]))
          with
          | Some m -> m.Items.amm_moderated = true && m.Items.amm_display = None
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "display",
                        obj
                          (show_display_fields
                          @ [
                              ( "annotation",
                                obj
                                  [
                                    ("kind", str "wellbeingHelpline");
                                    ("subject", str "prompt");
                                  ] );
                            ]) );
                    ]))
          with
          | Some m -> m.Items.amm_moderated = false && m.Items.amm_display <> None
          | None -> false) );
    ( "display_block_hide_version_strict",
      (match
         moderation_of
           (with_moderation
              (obj
                 [
                   ("moderated", J.Bool false);
                   ( "display",
                     obj
                       [
                         ("mode", str "block");
                         ("version", num 1);
                         ("reason", obj [ ("kind", str "protection") ]);
                       ] );
                 ]))
       with
       | Some m -> m.Items.amm_moderated = true && m.Items.amm_display = None
       | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "display",
                        obj
                          [
                            ("mode", str "block");
                            ("version", num 1);
                            ( "reason",
                              obj
                                [
                                  ("kind", str "cyber");
                                  ("trustedAccess", str "yes");
                                ] );
                          ] );
                    ]))
          with
          | Some m -> m.Items.amm_moderated = true
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "display",
                        obj
                          [
                            ("mode", str "block");
                            ("version", num 1);
                            ("reason", obj [ ("kind", str "cyber") ]);
                          ] );
                    ]))
          with
          | Some m -> m.Items.amm_moderated = false && m.Items.amm_display <> None
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "display",
                        obj
                          [
                            ("mode", str "hide");
                            ("version", num 2);
                            ( "replacement",
                              obj [ ("kind", str "wellbeingPromptHelpline") ] );
                          ] );
                    ]))
          with
          | Some m -> m.Items.amm_moderated = true
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "display",
                        obj
                          [
                            ("mode", str "hide");
                            ("version", num 1);
                            ( "replacement",
                              obj [ ("kind", str "wellbeingPromptHelpline") ] );
                          ] );
                    ]))
          with
          | Some m -> m.Items.amm_moderated = false && m.Items.amm_display <> None
          | None -> false) );
    ( "wellbeing_results_strict_or_dropped_whole",
      (match
         moderation_of
           (with_moderation
              (obj
                 [
                   ("moderated", J.Bool false);
                   ( "promptWellbeingResults",
                     J.Array
                       [
                         obj
                           [
                             ("scores", obj []);
                             ("labels", J.Array []);
                           ];
                       ] );
                 ]))
       with
       | Some m ->
           m.Items.amm_prompt_wellbeing_results = None
           && m.Items.amm_moderated = false
       | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool true);
                      ( "promptWellbeingResults",
                        J.Array
                          [
                            obj
                              [
                                ("inputItemId", str "user-1");
                                ("scores", obj [ ("risk", str "high") ]);
                                ("labels", J.Array []);
                              ];
                          ] );
                    ]))
          with
          | Some m ->
              m.Items.amm_prompt_wellbeing_results = None
              && m.Items.amm_moderated = true
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ("promptWellbeingResults", obj []);
                    ]))
          with
          | Some m -> m.Items.amm_prompt_wellbeing_results = None
          | None -> false)
      && (match
            moderation_of
              (with_moderation
                 (obj
                    [
                      ("moderated", J.Bool false);
                      ( "promptWellbeingResults",
                        J.Array
                          [
                            obj
                              [
                                ("inputItemId", str "user-1");
                                ( "scores",
                                  obj
                                    [
                                      ("zeta", J.Number "0.5");
                                      ("alpha", J.Number "0.25");
                                    ] );
                                ("labels", J.Array [ str "ok" ]);
                              ];
                          ] );
                    ]))
          with
          | Some m -> (
              match m.Items.amm_prompt_wellbeing_results with
              | Some [ r ] ->
                  r.Items.pwr_scores
                  = [ ("alpha", "0.25"); ("zeta", "0.5") ]
              | _ -> false)
          | None -> false) );
    ( "targeted_moderation_strict",
      is_error
        (Items.targeted_answer_moderation_of_json
           (obj [ ("moderated", J.Bool true) ]))
      && is_error
           (Items.targeted_answer_moderation_of_json
              (obj [ ("item_id", str "agent-1") ]))
      && is_error
           (Items.targeted_answer_moderation_of_json
              (obj
                 [
                   ("item_id", str "agent-1");
                   ("item_id", str "agent-2");
                   ("moderated", J.Bool true);
                 ]))
      && (match
            Items.targeted_answer_moderation_of_json
              (obj
                 [ ("item_id", str "agent-1"); ("moderated", J.Bool true) ])
          with
          | Ok t ->
              t.Items.tam_item_id = "agent-1" && t.Items.tam_moderated = true
          | Error _ -> false) );
    ( "gate_turn_item_roundtrip_skip_fields",
      is_error (message_item_gate (obj (without agent_fields "id")))
      && is_error
           (message_item_gate
              (obj
                 (with_moderation
                    (obj [ ("moderated", str "false") ]))))
      && is_ok (message_item_gate (obj user_fields))
      && (match agent_of (agent_fields @ [ ("content_format", str "forged") ]) with
          | Some i ->
              i.Items.ami_content_format = None
              && J.find "content_format"
                   (Items.turn_item_to_json (Items.Item_agent_message i))
                 = None
              && Items.turn_item_of_json
                   (Items.turn_item_to_json (Items.Item_agent_message i))
                 = Ok (Items.Item_agent_message i)
          | None -> false)
      && (match user_of user_fields with
          | Some i ->
              Items.turn_item_of_json
                (Items.turn_item_to_json (Items.Item_user_message i))
              = Ok (Items.Item_user_message i)
          | None -> false)
      && (match fco_of fco_fields with
          | Some i ->
              Items.turn_item_of_json
                (Items.turn_item_to_json
                   (Items.Item_function_call_output i))
              = Ok (Items.Item_function_call_output i)
          | None -> false)
      && List.length wiring_registry = 8
      && Models.message_phase_of_string "final_answer" <> None
      && Payloads.memory_citation_of_json
           (obj [ ("entries", J.Array []); ("rolloutIds", J.Array []) ])
         |> is_ok );
  ]

let check_count = List.length checks
