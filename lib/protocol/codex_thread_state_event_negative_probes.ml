(* Protocol round 59: adversarial negative probes over the
   thread-state / notice / review auxiliary event wire
   (thread_settings_applied, environment_connected /
   environment_disconnected, thread_goal_updated,
   thread_queue_changed, deprecation_notice, stream_error,
   turn_diff, entered_review_mode, exited_review_mode),
   continuing rounds 48-58. Primary occurrence census is
   complete; each probe is a wire that necessarily violates
   an upstream serde constraint (protocol.rs
   ThreadSettingsAppliedEvent, ThreadSettingsSnapshot,
   SpawnServiceTierOverride, GuardianRetentionPolicy,
   EnvironmentConnectionEvent, ThreadGoalUpdatedEvent,
   ThreadGoal, ThreadGoalStatus, ThreadQueueChangedEvent,
   DeprecationNoticeEvent, StreamErrorEvent, TurnDiffEvent,
   EnteredReviewModeEvent, ExitedReviewModeEvent,
   ReviewTarget, ReviewOutputEvent, ReviewFinding,
   ReviewCodeLocation, ReviewLineRange) and asserts
   interception on the main path (event_msg_of_json, reached
   from rollout replay) or the gate sub-path, never a
   fail-open default: a missing snapshot / goal / review
   target must not be fabricated, a malformed
   permission_profile must not degrade to disabled, an
   approval policy / reviewer / goal status near-miss must
   not default, Option fields must not be cleared on a
   wrong type, list elements must not be dropped, a
   snake_case thread_id must not satisfy the camelCase
   threadId wire, and a duplicate known field must not let
   the first spelling win. Controls pin the upstream
   defaults that do exist (Option fields missing-as-None,
   disabled_plugin_ids and tokenBudget serde defaults,
   codex_error_info unknown future tag as Other, unknown
   extra fields ignored, no deny_unknown_fields) so
   strictness does not overshoot. Registered divergence,
   not probed: thread_id is a UUID upstream and snapshot
   cwd an AbsolutePathBuf, but the occx wire carries plain
   strings and established fixtures use non-UUID ids.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round59

let wiring_registry =
  [
    ("thread_settings_applied_event_of_json_result", Reached_inside_protocol);
    ("environment_connection_event_of_json_result", Reached_inside_protocol);
    ("thread_goal_updated_event_of_json_result", Reached_inside_protocol);
    ("thread_queue_changed_event_of_json_result", Reached_inside_protocol);
    ("deprecation_notice_event_of_json_result", Reached_inside_protocol);
    ("stream_error_event_of_json_result", Reached_inside_protocol);
    ("turn_diff_event_of_json_result", Reached_inside_protocol);
    ("entered_review_mode_event_of_json_result", Reached_inside_protocol);
    ("exited_review_mode_event_of_json_result", Reached_inside_protocol);
    ("thread_settings_snapshot_of_json", Reached_inside_protocol);
    ("thread_goal_of_json", Reached_inside_protocol);
    ("review_target_of_json", Reached_inside_protocol);
    ("review_output_event_of_json", Reached_inside_protocol);
    ("thread_state_event_gate", Gate_connected_round59);
  ]

(* Gate sub-path: a thread-state / notice / review event off
   the wire is only honoured when it parses strictly. *)
let thread_state_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false
let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = thread_state_event_gate (event tag fields)
let strings xs = J.Array (List.map (fun s -> J.String s) xs)

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let snapshot_fields =
  [
    ("model", J.String "gpt-5");
    ("model_provider_id", J.String "openai");
    ("approval_policy", J.String "never");
    ("approvals_reviewer", J.String "user");
    ( "permission_profile",
      obj [ ("type", J.String "disabled") ] );
    ("cwd", J.String "/work");
    ( "collaboration_mode",
      obj
        [
          ("mode", J.String "default");
          ( "settings",
            obj
              [
                ("model", J.String "gpt-5");
                ("reasoning_effort", J.Null);
                ("developer_instructions", J.Null);
              ] );
        ] );
  ]

let settings_fields =
  [
    ("thread_id", J.String "thread-1");
    ("thread_settings", obj snapshot_fields);
  ]

let with_snapshot fields =
  set_field settings_fields "thread_settings" (obj fields)

let env_fields = [ ("environment_id", J.String "env-1") ]

let goal_fields =
  [
    ("threadId", J.String "thread-1");
    ("objective", J.String "ship it");
    ("status", J.String "active");
    ("tokensUsed", J.Number "10");
    ("timeUsedSeconds", J.Number "20");
    ("createdAt", J.Number "100");
    ("updatedAt", J.Number "200");
  ]

let goal_updated_fields =
  [
    ("threadId", J.String "thread-1");
    ("turnId", J.String "turn-1");
    ("goal", obj goal_fields);
  ]

let queue_fields = [ ("threadId", J.String "thread-1") ]

let deprecation_fields =
  [ ("summary", J.String "old flag"); ("details", J.String "use new") ]

let stream_fields =
  [
    ("message", J.String "boom");
    ("codex_error_info", J.String "bad_request");
    ("additional_details", J.String "retrying");
  ]

let diff_fields = [ ("unified_diff", J.String "--- a\n+++ b\n") ]

let entered_fields =
  [
    ( "target",
      obj
        [ ("type", J.String "baseBranch"); ("branch", J.String "main") ] );
    ("user_facing_hint", J.String "reviewing");
    ("turn_id", J.String "turn-1");
    ("item_id", J.String "item-1");
  ]

let finding_fields =
  [
    ("title", J.String "bug");
    ("body", J.String "details");
    ("confidence_score", J.Number "0.9");
    ("priority", J.Number "1");
    ( "code_location",
      obj
        [
          ("absolute_file_path", J.String "/work/a.ml");
          ( "line_range",
            obj [ ("start", J.Number "3"); ("end", J.Number "5") ] );
        ] );
  ]

let review_output_fields =
  [
    ("findings", J.Array [ obj finding_fields ]);
    ("overall_correctness", J.String "incorrect");
    ("overall_explanation", J.String "one bug");
    ("overall_confidence_score", J.Number "0.8");
  ]

let exited_fields =
  [
    ("turn_id", J.String "turn-1");
    ("item_id", J.String "item-1");
    ("review_output", obj review_output_fields);
  ]

let checks =
  [
    ( "thread settings snapshot is not fabricated",
      is_error
        (thread_state_event_gate
           (drop_field
              (("type", J.String "thread_settings_applied") :: settings_fields)
              "thread_settings"))
      && is_error
           (gate "thread_settings_applied"
              (set_field settings_fields "thread_settings" (J.String "x")))
      && is_error
           (gate "thread_settings_applied"
              (set_field settings_fields "thread_id" (J.Number "1"))) );
    ( "snapshot required identity is not fabricated empty",
      is_error
        (gate "thread_settings_applied"
           (with_snapshot
              (List.filter (fun (k, _) -> k <> "model") snapshot_fields)))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (set_field snapshot_fields "model_provider_id" J.Null)))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (List.filter (fun (k, _) -> k <> "cwd") snapshot_fields))) );
    ( "snapshot approval and reviewer near-miss do not default",
      is_error
        (gate "thread_settings_applied"
           (with_snapshot
              (set_field snapshot_fields "approval_policy"
                 (J.String "neverr"))))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (List.filter
                    (fun (k, _) -> k <> "approval_policy")
                    snapshot_fields)))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (set_field snapshot_fields "approvals_reviewer"
                    (J.String "userr")))) );
    ( "snapshot permission profile does not degrade to disabled",
      is_error
        (gate "thread_settings_applied"
           (with_snapshot
              (List.filter
                 (fun (k, _) -> k <> "permission_profile")
                 snapshot_fields)))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (set_field snapshot_fields "permission_profile"
                    (obj [ ("type", J.String "managed") ]))))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (set_field snapshot_fields "permission_profile"
                    (obj [ ("type", J.String "disabledd") ])))) );
    ( "snapshot collaboration mode is not fabricated",
      is_error
        (gate "thread_settings_applied"
           (with_snapshot
              (List.filter
                 (fun (k, _) -> k <> "collaboration_mode")
                 snapshot_fields)))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (set_field snapshot_fields "collaboration_mode"
                    (obj [ ("mode", J.String "default") ]))))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (set_field snapshot_fields "collaboration_mode"
                    (obj
                       [
                         ("mode", J.String "defaultt");
                         ( "settings",
                           obj [ ("model", J.String "gpt-5") ] );
                       ])))) );
    ( "snapshot option fields are not cleared on wrong type",
      is_error
        (gate "thread_settings_applied"
           (with_snapshot
              (snapshot_fields @ [ ("service_tier", J.Number "1") ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("reasoning_summary", J.String "autoo") ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("personality", J.String "friendlyy") ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("requested_approvals_reviewer", J.String "userr") ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("active_permission_profile", obj []) ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("reasoning_effort", J.Number "1") ]))) );
    ( "snapshot list elements are not dropped",
      is_error
        (gate "thread_settings_applied"
           (with_snapshot
              (snapshot_fields
              @ [ ("spawn_environment_ids", J.Array [ J.Number "1" ]) ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("disabled_plugin_ids", J.String "p1") ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("runtime_workspace_roots", J.Array [ J.Null ]) ]))) );
    ( "snapshot nested override and retention are strict",
      is_error
        (gate "thread_settings_applied"
           (with_snapshot
              (snapshot_fields
              @ [ ("spawn_service_tier_override", J.String "x") ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [
                     ( "spawn_service_tier_override",
                       obj [ ("inherited_service_tier", J.Number "1") ] );
                   ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [
                     ( "guardian_retention",
                       obj [ ("assistant_record_bytes", J.Number "-1") ] );
                   ])))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [
                     ( "guardian_retention",
                       obj [ ("user_record_bytes", J.String "10") ] );
                   ]))) );
    ( "environment identity is not fabricated empty",
      is_error (gate "environment_connected" [])
      && is_error
           (gate "environment_disconnected"
              [ ("environment_id", J.Number "1") ]) );
    ( "thread goal updated identity and goal are not fabricated",
      is_error
        (thread_state_event_gate
           (drop_field
              (("type", J.String "thread_goal_updated")
              :: goal_updated_fields)
              "goal"))
      && is_error
           (gate "thread_goal_updated"
              (set_field goal_updated_fields "threadId" J.Null))
      && is_error
           (gate "thread_goal_updated"
              (set_field goal_updated_fields "turnId" (J.Number "1"))) );
    ( "thread goal nested fields and status are strict",
      is_error
        (gate "thread_goal_updated"
           (set_field goal_updated_fields "goal"
              (obj (set_field goal_fields "status" (J.String "activ")))))
      && is_error
           (gate "thread_goal_updated"
              (set_field goal_updated_fields "goal"
                 (obj
                    (List.filter (fun (k, _) -> k <> "objective") goal_fields))))
      && is_error
           (gate "thread_goal_updated"
              (set_field goal_updated_fields "goal"
                 (obj
                    (set_field goal_fields "tokensUsed" (J.String "10")))))
      && is_error
           (gate "thread_goal_updated"
              (set_field goal_updated_fields "goal"
                 (obj (goal_fields @ [ ("tokenBudget", J.String "5") ])))) );
    ( "thread queue changed requires camelCase threadId",
      is_error (gate "thread_queue_changed" [])
      && is_error
           (gate "thread_queue_changed"
              [ ("thread_id", J.String "thread-1") ])
      && is_error
           (gate "thread_queue_changed" [ ("threadId", J.Number "1") ]) );
    ( "deprecation notice summary and details are strict",
      is_error (gate "deprecation_notice" [ ("details", J.String "x") ])
      && is_error
           (gate "deprecation_notice"
              (set_field deprecation_fields "summary" (J.Number "1")))
      && is_error
           (gate "deprecation_notice"
              (set_field deprecation_fields "details" (J.Bool true))) );
    ( "stream error message and details are strict",
      is_error (gate "stream_error" [])
      && is_error
           (gate "stream_error"
              (set_field stream_fields "message" J.Null))
      && is_error
           (gate "stream_error"
              (set_field stream_fields "additional_details" (J.Number "1"))) );
    ( "stream error info malformed variant is not cleared",
      is_error
        (gate "stream_error"
           (set_field stream_fields "codex_error_info"
              (J.String "http_connection_failed")))
      && is_error
           (gate "stream_error"
              (set_field stream_fields "codex_error_info"
                 (obj
                    [
                      ( "http_connection_failed",
                        obj [ ("http_status_code", J.Number "70000") ] );
                    ])))
      && is_error
           (gate "stream_error"
              (set_field stream_fields "codex_error_info" (J.Number "1"))) );
    ( "turn diff is not fabricated empty",
      is_error (gate "turn_diff" [])
      && is_error (gate "turn_diff" [ ("unified_diff", J.Bool true) ]) );
    ( "entered review target is not fabricated uncommitted",
      is_error
        (thread_state_event_gate
           (drop_field
              (("type", J.String "entered_review_mode") :: entered_fields)
              "target"))
      && is_error
           (gate "entered_review_mode"
              (set_field entered_fields "target"
                 (obj [ ("type", J.String "baseBranchh") ])))
      && is_error
           (gate "entered_review_mode"
              (set_field entered_fields "target"
                 (obj [ ("type", J.String "baseBranch") ])))
      && is_error
           (gate "entered_review_mode"
              (set_field entered_fields "target"
                 (obj
                    [
                      ("type", J.String "commit");
                      ("sha", J.String "abc");
                      ("title", J.Number "1");
                    ])))
      && is_error
           (gate "entered_review_mode"
              (set_field entered_fields "target"
                 (obj [ ("type", J.String "custom") ]))) );
    ( "entered review option fields are not cleared",
      is_error
        (gate "entered_review_mode"
           (set_field entered_fields "user_facing_hint" (J.Number "1")))
      && is_error
           (gate "entered_review_mode"
              (set_field entered_fields "turn_id" (J.Bool true)))
      && is_error
           (gate "entered_review_mode"
              (set_field entered_fields "item_id" (J.Number "1"))) );
    ( "exited review output malformed is not cleared",
      is_error
        (gate "exited_review_mode"
           (set_field exited_fields "review_output" (J.String "x")))
      && is_error
           (gate "exited_review_mode"
              (set_field exited_fields "review_output"
                 (obj
                    (List.filter
                       (fun (k, _) -> k <> "findings")
                       review_output_fields))))
      && is_error
           (gate "exited_review_mode"
              (set_field exited_fields "review_output"
                 (obj
                    (set_field review_output_fields
                       "overall_confidence_score" (J.String "0.8")))))
      && is_error
           (gate "exited_review_mode"
              (set_field exited_fields "turn_id" (J.Number "1"))) );
    ( "review finding fields are strict and bounded",
      is_error
        (gate "exited_review_mode"
           (set_field exited_fields "review_output"
              (obj
                 (set_field review_output_fields "findings"
                    (J.Array
                       [
                         obj
                           (List.filter
                              (fun (k, _) -> k <> "title")
                              finding_fields);
                       ])))))
      && is_error
           (gate "exited_review_mode"
              (set_field exited_fields "review_output"
                 (obj
                    (set_field review_output_fields "findings"
                       (J.Array
                          [
                            obj
                              (set_field finding_fields "priority"
                                 (J.Number "1.5"));
                          ])))))
      && is_error
           (gate "exited_review_mode"
              (set_field exited_fields "review_output"
                 (obj
                    (set_field review_output_fields "findings"
                       (J.Array
                          [
                            obj
                              (set_field finding_fields "code_location"
                                 (obj
                                    [
                                      ( "absolute_file_path",
                                        J.String "/work/a.ml" );
                                      ( "line_range",
                                        obj
                                          [
                                            ("start", J.Number "-1");
                                            ("end", J.Number "5");
                                          ] );
                                    ]));
                          ])))))
      && is_error
           (gate "exited_review_mode"
              (set_field exited_fields "review_output"
                 (obj
                    (set_field review_output_fields "findings"
                       (J.Array
                          [
                            obj
                              (List.filter
                                 (fun (k, _) -> k <> "code_location")
                                 finding_fields);
                          ]))))) );
    ( "duplicate known fields do not let first spelling win",
      is_error
        (gate "thread_settings_applied"
           (settings_fields @ [ ("thread_id", J.String "thread-2") ]))
      && is_error
           (gate "thread_settings_applied"
              (with_snapshot (snapshot_fields @ [ ("model", J.String "x") ])))
      && is_error
           (gate "environment_connected"
              (env_fields @ [ ("environment_id", J.String "env-2") ]))
      && is_error
           (gate "thread_goal_updated"
              (set_field goal_updated_fields "goal"
                 (obj (goal_fields @ [ ("status", J.String "paused") ]))))
      && is_error
           (gate "stream_error"
              (stream_fields @ [ ("message", J.String "again") ]))
      && is_error
           (gate "entered_review_mode"
              (entered_fields
              @ [ ("target", obj [ ("type", J.String "custom");
                                   ("instructions", J.String "x") ]) ])) );
    ( "thread state upstream defaults control",
      is_ok
        (thread_state_event_gate
           (drop_field
              (("type", J.String "thread_settings_applied") :: settings_fields)
              "thread_id"))
      && is_ok
           (gate "thread_goal_updated"
              (List.filter (fun (k, _) -> k <> "turnId") goal_updated_fields))
      && is_ok (gate "deprecation_notice" [ ("summary", J.String "old") ])
      && is_ok (gate "stream_error" [ ("message", J.String "boom") ])
      && is_ok
           (gate "stream_error"
              [
                ("message", J.String "boom");
                ("codex_error_info", J.String "future_error_kind");
              ])
      && is_ok (gate "exited_review_mode" [])
      && is_ok
           (gate "exited_review_mode" [ ("review_output", J.Null) ])
      && is_ok
           (gate "entered_review_mode"
              [ ("target", obj [ ("type", J.String "uncommittedChanges") ]) ])
      && is_ok
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields
                 @ [ ("disabled_plugin_ids", strings [ "p1" ]) ]))) );
    ( "thread state unknown extra fields control",
      is_ok
        (gate "environment_connected"
           (env_fields @ [ ("future_field", J.Number "1") ]))
      && is_ok
           (gate "turn_diff" (diff_fields @ [ ("future_field", J.Bool true) ]))
      && is_ok
           (gate "thread_settings_applied"
              (with_snapshot
                 (snapshot_fields @ [ ("future_field", J.Number "1") ]))) );
    ( "thread state gate subpath triggers strict path",
      is_error (gate "environment_connected" [])
      && is_ok (gate "thread_settings_applied" settings_fields)
      && is_ok (gate "environment_connected" env_fields)
      && is_ok (gate "environment_disconnected" env_fields)
      && is_ok (gate "thread_goal_updated" goal_updated_fields)
      && is_ok (gate "thread_queue_changed" queue_fields)
      && is_ok (gate "deprecation_notice" deprecation_fields)
      && is_ok (gate "stream_error" stream_fields)
      && is_ok (gate "turn_diff" diff_fields)
      && is_ok (gate "entered_review_mode" entered_fields)
      && is_ok (gate "exited_review_mode" exited_fields)
      && List.length wiring_registry = 14 );
  ]

let check_count = List.length checks
