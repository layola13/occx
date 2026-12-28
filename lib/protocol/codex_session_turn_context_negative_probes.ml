(* Protocol round 64: adversarial negative probes over the
   SessionMeta / SessionMetaLine / TurnContextItem interiors
   (protocol/src/protocol.rs), the leniency registered in
   round 62 below the rollout envelope. Primary occurrence
   census is complete; rounds 48-63 closed the event, rollout
   and response-item wires. This round covers the persisted
   provenance and constraint records rollout replay honours:
   session identity / creator / fork parentage / source /
   base_instructions provenance / dynamic tools / capability
   roots / history position / context window / git, and the
   turn approval policy / permission profile / legacy sandbox
   / reviewer / collaboration / cyber program. Each probe is
   a wire that necessarily violates an upstream serde
   constraint and asserts interception on the main path
   (session_meta_line_of_json / turn_context_item_of_json via
   rollout replay, session_meta_of_json direct) or the gate
   sub-paths, never a fail-open default: required scalars must
   not be fabricated empty, malformed provenance must not be
   cleared to None, a malformed permission_profile must not
   fall back to legacy sandbox grants, malformed sibling
   policy fields must not be ignored because a valid profile
   wins, and duplicate known fields must not let the first
   spelling win. Controls pin upstream defaults and
   degradations: Option/default fields absent, the line-level
   session_id fallback and Value duplicate collapse
   (last spelling wins, flatten via serde_json::Value),
   serde(other) unknown source, ThreadSource feature labels,
   agent_type alias, sanitized repository_url degradation,
   on-failure approval alias, custom reasoning effort,
   malformed split-policy restricted fallback, unknown extra
   fields ignored. Registered divergences, not probed: thread
   ids are UUIDs upstream but the occx wire carries plain
   strings, and a relative turn cwd may resolve against the
   AbsolutePathBuf guard base upstream. ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Models = Codex_models

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* rollout replay / typed payloads *)
  | Gate_connected_round64

let wiring_registry =
  [
    ("session_meta_of_json", Reached_inside_protocol);
    ("session_meta_line_of_json", Reached_inside_protocol);
    ("turn_context_item_of_json", Reached_inside_protocol);
    ("git_info_of_json_result", Reached_inside_protocol);
    ("session_source_of_json", Reached_inside_protocol);
    ("selected_capability_root_of_json", Reached_inside_protocol);
    ("session_meta_gate", Gate_connected_round64);
    ("turn_context_gate", Gate_connected_round64);
  ]

(* Gate sub-paths: persisted provenance / constraint records
   off the wire are only honoured when they parse strictly. *)
let session_meta_gate json = Proto.session_meta_line_of_json json
let turn_context_gate json = Proto.turn_context_item_of_json json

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

let line fields = Proto.session_meta_line_of_json (obj fields)
let meta fields = Proto.session_meta_of_json (obj fields)

let turn_fields =
  [
    ("cwd", str "/tmp");
    ("approval_policy", str "never");
    ("permission_profile", Models.permission_profile_to_json Models.Permission_disabled);
    ("model", str "gpt-5");
    ("summary", str "auto");
  ]

let turn fields = Proto.turn_context_item_of_json (obj fields)

let sandbox_danger = obj [ ("type", str "danger-full-access") ]

let checks =
  [
    ( "meta_required_scalars_not_fabricated",
      List.for_all
        (fun key -> is_error (line (without meta_fields key)))
        [ "id"; "timestamp"; "cwd"; "originator"; "cli_version" ]
      && is_error (meta (without meta_fields "session_id"))
      && is_ok (line meta_fields) );
    ( "meta_required_scalars_wrong_type",
      List.for_all
        (fun key -> is_error (line (set_field meta_fields key (num 1))))
        [
          "session_id"; "id"; "timestamp"; "cwd"; "originator"; "cli_version";
        ]
      && is_error (line (set_field meta_fields "cwd" J.Null)) );
    ( "meta_provenance_options_wrong_type_not_cleared",
      List.for_all
        (fun key ->
          is_error (line (meta_fields @ [ (key, num 1) ])))
        [
          "creator_user_id";
          "creator_account_id";
          "forked_from_id";
          "parent_thread_id";
          "agent_nickname";
          "agent_role";
          "agent_path";
          "memory_mode";
        ] );
    ( "meta_flags_and_ordinals_strict",
      is_error (line (meta_fields @ [ ("account_scoped", str "yes") ]))
      && is_error (line (meta_fields @ [ ("attached_thread", num 1) ]))
      && is_error
           (line (meta_fields @ [ ("forked_from_ordinal_exclusive", num (-1)) ]))
      && is_error
           (line
              (meta_fields
              @ [ ("subagent_history_start_ordinal", J.Number "1.5") ]))
      && is_ok (line (meta_fields @ [ ("account_scoped", J.Bool true) ])) );
    ( "meta_roots_not_filtered",
      is_error
        (line
           (meta_fields
           @ [ ("runtime_workspace_roots", J.Array [ str "/tmp"; num 1 ]) ]))
      && is_error
           (line (meta_fields @ [ ("runtime_workspace_roots", str "/tmp") ]))
      && is_error
           (line
              (meta_fields
              @ [
                  ( "selected_capability_roots",
                    J.Array [ obj [ ("id", str "r1") ] ] );
                ]))
      && is_error
           (line (meta_fields @ [ ("selected_capability_roots", obj []) ])) );
    ( "meta_source_bad_content_not_defaulted",
      List.for_all
        (fun v -> is_error (line (set_field meta_fields "source" v)))
        [
          num 1;
          J.Bool true;
          obj [ ("custom", num 1) ];
          obj [ ("internal", str "bogus") ];
          obj [ ("internal", num 1) ];
          obj [ ("subagent", str "bogus") ];
          obj [ ("subagent", num 1) ];
        ] );
    ( "meta_source_thread_spawn_interior_strict",
      let spawn inner =
        obj [ ("subagent", obj [ ("thread_spawn", obj inner) ]) ]
      in
      is_error
        (line
           (set_field meta_fields "source"
              (spawn [ ("depth", num 1) ])))
      && is_error
           (line
              (set_field meta_fields "source"
                 (spawn
                    [
                      ("parent_thread_id", str "p");
                      ("depth", str "deep");
                    ])))
      && is_error
           (line
              (set_field meta_fields "source"
                 (spawn
                    [
                      ("parent_thread_id", str "p");
                      ("depth", num 1);
                      ("agent_path", num 1);
                    ])))
      && (match
            line
              (set_field meta_fields "source"
                 (obj
                    [
                      ( "sub_agent",
                        obj
                          [
                            ( "thread_spawn",
                              obj
                                [
                                  ("parent_thread_id", str "p");
                                  ("depth", num 1);
                                ] );
                          ] );
                    ]))
          with
          | Ok l -> l.meta.source = Proto.Source_unknown
          | Error _ -> false) );
    ( "meta_thread_source_history_multi_agent_strict",
      is_error (line (meta_fields @ [ ("thread_source", num 1) ]))
      && is_error (line (meta_fields @ [ ("history_mode", num 1) ]))
      && is_error (line (meta_fields @ [ ("history_mode", str "future") ]))
      && is_error (line (meta_fields @ [ ("multi_agent_version", str "v9") ]))
      && is_error (line (meta_fields @ [ ("multi_agent_version", num 2) ])) );
    ( "meta_base_instructions_and_provider_not_cleared",
      is_error (line (set_field meta_fields "model_provider" (num 1)))
      && List.for_all
           (fun v ->
             is_error (line (set_field meta_fields "base_instructions" v)))
           [
             str "be helpful";
             obj [ ("provenance", obj [ ("type", str "custom") ]) ];
             obj [ ("text", num 1) ];
             obj
               [
                 ("text", str "x");
                 ("provenance", obj [ ("type", str "forged") ]);
               ];
             obj
               [
                 ("text", str "x");
                 ("provenance", obj [ ("type", str "model") ]);
               ];
           ] );
    ( "meta_history_base_and_context_window_not_fabricated",
      List.for_all
        (fun v -> is_error (line (meta_fields @ [ ("history_base", v) ])))
        [
          str "x";
          obj [ ("thread_id", str "t") ];
          obj
            [
              ("thread_id", str "t");
              ("end_ordinal_exclusive", num (-1));
              ("end_byte_offset", num 0);
            ];
          obj
            [
              ("thread_id", num 1);
              ("end_ordinal_exclusive", num 1);
              ("end_byte_offset", num 2);
            ];
        ]
      && List.for_all
           (fun v ->
             is_error (line (meta_fields @ [ ("context_window", v) ])))
           [
             str "x";
             obj [];
             obj [ ("window_id", num 1) ];
             obj [ ("window_id", obj [ ("salt", str "window") ]) ];
           ]
      && is_ok
           (line
              (meta_fields
              @ [ ("context_window", obj [ ("window_id", str "w1") ]) ])) );
    ( "meta_dynamic_tools_wrong_shape_not_cleared",
      is_error (line (meta_fields @ [ ("dynamic_tools", obj []) ]))
      && is_error (line (meta_fields @ [ ("dynamic_tools", str "x") ]))
      && is_error
           (line
              (meta_fields
              @ [
                  ( "dynamic_tools",
                    J.Array [ obj [ ("type", str "function") ] ] );
                ])) );
    ( "meta_git_interior_strict",
      is_error (line (meta_fields @ [ ("git", str "x") ]))
      && is_error
           (line (meta_fields @ [ ("git", obj [ ("commit_hash", num 1) ]) ]))
      && is_error
           (line (meta_fields @ [ ("git", obj [ ("branch", J.Bool true) ]) ]))
      && is_error
           (line
              (meta_fields
              @ [ ("git", obj [ ("repository_url", num 1) ]) ])) );
    ( "meta_duplicate_known_and_alias_fields",
      is_error (meta (dup meta_fields "id" (str "thread-2")))
      && is_error (meta (dup meta_fields "source" (str "exec")))
      && is_error
           (meta
              (meta_fields
              @ [ ("agent_role", str "a"); ("agent_type", str "b") ]))
      && is_error
           (meta
              (set_field meta_fields "base_instructions"
                 (obj [ ("text", str "x"); ("text", str "y") ]))) );
    ( "meta_controls_defaults_and_degradations",
      (match line (without meta_fields "session_id") with
       | Ok l -> l.meta.session_id = "thread-1"
       | Error _ -> false)
      && is_ok (line (without meta_fields "source"))
      && (match line (set_field meta_fields "source" (str "future")) with
          | Ok l -> l.meta.source = Proto.Source_unknown
          | Error _ -> false)
      && (match
            line (meta_fields @ [ ("thread_source", str "automation") ])
          with
          | Ok l -> l.meta.thread_source = Some (Proto.Thread_feature "automation")
          | Error _ -> false)
      && is_ok (line (meta_fields @ [ ("agent_type", str "worker") ]))
      && (match
            line
              (meta_fields
              @ [ ("git", obj [ ("repository_url", str "not a url") ]) ])
          with
          | Ok l -> (
              match l.git with
              | Some g -> g.repository_url = None
              | None -> false)
          | Error _ -> false)
      && is_ok (line (set_field meta_fields "cwd" (str "relative")))
      && is_ok (line (meta_fields @ [ ("future_field", num 1) ]))
      && is_ok (meta (dup meta_fields "future_field" (num 1)
                       @ [ ("future_field", num 2) ])) );
    ( "turn_required_scalars_not_fabricated",
      List.for_all
        (fun key -> is_error (turn (without turn_fields key)))
        [ "cwd"; "approval_policy"; "model" ]
      && List.for_all
           (fun key -> is_error (turn (set_field turn_fields key (num 1))))
           [ "cwd"; "model" ]
      && is_ok (turn turn_fields) );
    ( "turn_approval_policy_not_downgraded",
      is_error (turn (set_field turn_fields "approval_policy" (str "bogus")))
      && is_error (turn (set_field turn_fields "approval_policy" (num 1)))
      && is_error
           (turn
              (set_field turn_fields "approval_policy"
                 (obj [ ("granular", obj [ ("rules", J.Bool true) ]) ])))
      && is_error
           (turn
              (set_field turn_fields "approval_policy"
                 (obj
                    [
                      ( "granular",
                        obj
                          [
                            ("sandbox_approval", str "yes");
                            ("rules", J.Bool true);
                            ("mcp_elicitations", J.Bool false);
                          ] );
                    ]))) );
    ( "turn_malformed_profile_no_legacy_fallback",
      is_error
        (turn
           (set_field turn_fields "permission_profile" (str "disabled")
           @ [ ("sandbox_policy", sandbox_danger) ]))
      && is_error
           (turn
              (set_field turn_fields "permission_profile"
                 (obj [ ("type", str "bogus") ])
              @ [ ("sandbox_policy", sandbox_danger) ]))
      && is_error
           (turn
              (set_field turn_fields "permission_profile"
                 (obj [ ("type", str "external") ])
              @ [ ("sandbox_policy", sandbox_danger) ])) );
    ( "turn_malformed_sibling_policies_not_ignored",
      is_error
        (turn
           (turn_fields
           @ [ ("sandbox_policy", obj [ ("type", str "bogus") ]) ]))
      && is_error (turn (turn_fields @ [ ("sandbox_policy", str "x") ]))
      && is_error
           (turn
              (turn_fields
              @ [ ("file_system_sandbox_policy", str "x") ]))
      && is_error
           (turn
              (turn_fields
              @ [
                  ( "file_system_sandbox_policy",
                    obj [ ("kind", str "bogus"); ("entries", J.Array []) ] );
                ])) );
    ( "turn_reviewer_and_active_profile_not_cleared",
      is_error (turn (turn_fields @ [ ("approvals_reviewer", str "bogus") ]))
      && is_error (turn (turn_fields @ [ ("approvals_reviewer", num 1) ]))
      && is_error
           (turn (turn_fields @ [ ("active_permission_profile", obj []) ]))
      && is_error
           (turn
              (turn_fields
              @ [ ("active_permission_profile", obj [ ("id", num 1) ]) ])) );
    ( "turn_collaboration_multi_cyber_not_cleared",
      is_error
        (turn
           (turn_fields
           @ [
               ( "collaboration_mode",
                 obj [ ("mode", str "bogus"); ("settings", obj []) ] );
             ]))
      && is_error (turn (turn_fields @ [ ("multi_agent_version", str "v9") ]))
      && is_error
           (turn (turn_fields @ [ ("cyber_access_program", str "bogus") ]))
      && is_error (turn (turn_fields @ [ ("cyber_access_program", num 1) ])) );
    ( "turn_effort_and_summary_not_cleared",
      is_error (turn (turn_fields @ [ ("effort", str "") ]))
      && is_error (turn (turn_fields @ [ ("effort", num 1) ]))
      && is_error (turn (set_field turn_fields "summary" (str "bogus")))
      && is_error (turn (set_field turn_fields "summary" (num 1))) );
    ( "turn_lists_and_option_scalars_not_filtered",
      is_error
        (turn
           (turn_fields
           @ [
               ( "direct_only_tool_namespaces",
                 J.Array [ str "a"; num 1 ] );
             ]))
      && is_error
           (turn (turn_fields @ [ ("disabled_plugin_ids", str "x") ]))
      && List.for_all
           (fun key -> is_error (turn (turn_fields @ [ (key, num 1) ])))
           [ "turn_id"; "root_turn_id"; "comp_hash" ]
      && is_error (turn (turn_fields @ [ ("realtime_active", str "yes") ])) );
    ( "turn_duplicate_known_fields",
      is_error (turn (dup turn_fields "model" (str "other")))
      && is_error (turn (dup turn_fields "approval_policy" (str "never")))
      && is_error
           (turn
              (dup turn_fields "permission_profile"
                 (Models.permission_profile_to_json Models.Permission_disabled)))
      && is_error
           (turn
              (turn_fields
              @ [
                  ("sandbox_policy", sandbox_danger);
                  ("sandbox_policy", sandbox_danger);
                ])) );
    ( "turn_controls_aliases_and_defaults",
      (match
         turn (set_field turn_fields "approval_policy" (str "on-failure"))
       with
       | Ok t -> t.approval_policy = Codex_config_types.On_request
       | Error _ -> false)
      && is_ok (turn (turn_fields @ [ ("effort", str "custom-effort") ]))
      && is_ok (turn (without turn_fields "summary"))
      && is_ok (turn (turn_fields @ [ ("future_field", num 1) ]))
      && (match
            turn
              (without turn_fields "permission_profile"
              @ [
                  ("sandbox_policy", obj [ ("type", str "read-only") ]);
                  ( "file_system_sandbox_policy",
                    obj
                      [
                        ("kind", str "restricted");
                        ( "entries",
                          J.Array
                            [
                              obj
                                [
                                  ( "path",
                                    obj
                                      [
                                        ("type", str "path");
                                        ("path", str "://");
                                      ] );
                                  ("access", str "deny");
                                ];
                            ] );
                      ] );
                ])
          with
          | Ok t -> t.permission_profile <> None
          | Error _ -> false) );
    ( "line_value_duplicate_last_spelling_wins",
      (match line (dup meta_fields "id" (str "thread-2")) with
       | Ok l -> l.meta.id = "thread-2"
       | Error _ -> false)
      && (match
            line
              (meta_fields
              @ [
                  ("git", obj [ ("branch", str "a") ]);
                  ("git", obj [ ("branch", str "b") ]);
                ])
          with
          | Ok l -> (
              match l.git with Some g -> g.branch = Some "b" | None -> false)
          | Error _ -> false) );
    ( "gate_subpaths_intercept_forged_records",
      is_error
        (session_meta_gate
           (obj (set_field meta_fields "source" (num 1))))
      && is_error
           (turn_context_gate
              (obj
                 (set_field turn_fields "approval_policy" (str "bogus"))))
      && is_ok (session_meta_gate (obj meta_fields))
      && is_ok (turn_context_gate (obj turn_fields))
      && List.length wiring_registry = 8 );
  ]

let check_count = List.length checks
