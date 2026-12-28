(* Protocol round 55: adversarial negative probes over the
   turn lifecycle event wire (error / warning /
   guardian_warning / thread_rolled_back / turn_started /
   turn_complete / turn_aborted / token_count), continuing
   rounds 48-54. Primary occurrence census is complete;
   each probe is a wire that necessarily violates an
   upstream serde constraint (protocol.rs ErrorEvent,
   WarningEvent, ThreadRolledBackEvent, TurnStartedEvent,
   TurnCompleteEvent, TurnAbortedEvent, TokenCountEvent,
   TokenUsageInfo, TokenUsage, RateLimitSnapshot and its
   nested windows/credits/spend-control; turn_input.rs
   TurnAttribution; agent_path.rs AgentPath; account.rs
   PlanType) and asserts interception on the main path
   (event_msg_of_json, reached from rollout replay) or the
   gate sub-path, never a fail-open default: a near-miss
   abort reason must not become interrupted, a negative
   num_turns must not roll back zero turns, a malformed
   token usage / rate limit must not read as zero usage
   or no limit, a missing turn_id / message must not be
   fabricated empty. Controls pin the upstream defaults
   that do exist (codex_error_info serde(other) future
   tags, plan_type serde(other), collaboration_mode_kind
   default + aliases, cache_write_input_tokens default,
   Option fields missing-as-None per serde) so strictness
   does not overshoot. Registered divergence, not probed:
   unknown extra fields are ignored upstream (no
   deny_unknown_fields) and stay ignored here.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round55

let wiring_registry =
  [
    ("error_event_of_json_result", Reached_inside_protocol);
    ("warning_event_of_json_result", Reached_inside_protocol);
    ("thread_rolled_back_event_of_json_result", Reached_inside_protocol);
    ("turn_started_event_of_json_result", Reached_inside_protocol);
    ("turn_complete_event_of_json_result", Reached_inside_protocol);
    ("turn_aborted_event_of_json_result", Reached_inside_protocol);
    ("token_count_event_of_json_result", Reached_inside_protocol);
    ("turn_lifecycle_event_gate", Gate_connected_round55);
  ]

(* Gate sub-path: a turn lifecycle event off the wire is
   only honoured when it parses strictly end to end. *)
let turn_lifecycle_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let replace_field fields key value =
  obj (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)

let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = turn_lifecycle_event_gate (event tag fields)

let error_fields =
  [
    ("message", J.String "boom");
    ("codex_error_info", J.String "internal_server_error");
  ]

let attribution_fields =
  [
    ("turn_id", J.String "turn-1");
    ("turn_trigger", J.String "user");
    ("parent_turn_id", J.Null);
    ("initiating_agent_path", J.String "/root/worker_1");
    ("root_turn_id", J.String "turn-1");
  ]

let started_fields =
  [
    ("turn_id", J.String "turn-1");
    ("model_context_window", J.Number "200000");
    ("collaboration_mode_kind", J.String "plan");
    ("turn_attribution", obj attribution_fields);
  ]

let complete_fields =
  [
    ("turn_id", J.String "turn-1");
    ("last_agent_message", J.String "done");
    ("error", obj error_fields);
    ("duration_ms", J.Number "1500");
  ]

let aborted_fields =
  [
    ("turn_id", J.String "turn-1");
    ("reason", J.String "budget_limited");
  ]

let usage_fields =
  [
    ("input_tokens", J.Number "100");
    ("cached_input_tokens", J.Number "10");
    ("output_tokens", J.Number "20");
    ("reasoning_output_tokens", J.Number "5");
    ("total_tokens", J.Number "125");
  ]

let info_fields =
  [
    ("total_token_usage", obj usage_fields);
    ("last_token_usage", obj usage_fields);
    ("model_context_window", J.Number "200000");
  ]

let window_fields =
  [
    ("used_percent", J.Number "42.5");
    ("window_minutes", J.Number "300");
    ("resets_at", J.Number "1700000000");
  ]

let rate_limit_fields =
  [
    ("limit_id", J.String "codex");
    ("limit_name", J.Null);
    ( "primary", obj window_fields );
    ("secondary", J.Null);
    ( "credits",
      obj
        [
          ("has_credits", J.Bool true);
          ("unlimited", J.Bool false);
          ("balance", J.String "12.50");
        ] );
    ( "individual_limit",
      obj
        [
          ("unit", J.String "usd");
          ("limit", J.String "100");
          ("used", J.String "3");
          ("remaining_percent", J.Number "97");
          ("resets_at", J.Number "1700000000");
        ] );
    ("spend_control_reached", J.Bool false);
    ("plan_type", J.String "plus");
    ("rate_limit_reached_type", J.Null);
  ]

let token_count_fields =
  [ ("info", obj info_fields); ("rate_limits", obj rate_limit_fields) ]

(* mutate one field of a nested fixture, keeping the rest *)
let nested base key inner_fields inner_key value =
  replace_field (("type", J.String "token_count") :: base) key
    (replace_field inner_fields inner_key value)

let checks =
  [
    ( "error message is not fabricated empty",
      is_error (gate "error" [ ("codex_error_info", J.Null) ])
      && is_error (gate "error" [ ("message", J.Number "1") ])
      && is_error (gate "error" [ ("message", J.Null) ]) );
    ( "error codex_error_info wrong type is not cleared",
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "error") :: error_fields)
              "codex_error_info" (J.Number "7")))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "error") :: error_fields)
                 "codex_error_info" (J.String "http_connection_failed"))) );
    ( "warning message is required string",
      is_error (gate "warning" [])
      && is_error (gate "warning" [ ("message", J.Bool true) ])
      && is_ok (gate "warning" [ ("message", J.String "careful") ]) );
    ( "guardian warning message is required string",
      is_error (gate "guardian_warning" [])
      && is_error (gate "guardian_warning" [ ("message", J.Array []) ])
      && is_ok (gate "guardian_warning" [ ("message", J.String "careful") ]) );
    ( "thread rolled back num_turns is u32 required",
      is_error (gate "thread_rolled_back" [])
      && is_error (gate "thread_rolled_back" [ ("num_turns", J.Number "-1") ])
      && is_error
           (gate "thread_rolled_back" [ ("num_turns", J.Number "4294967296") ])
      && is_error (gate "thread_rolled_back" [ ("num_turns", J.Number "1.5") ])
      && is_ok (gate "thread_rolled_back" [ ("num_turns", J.Number "2") ]) );
    ( "turn started turn_id is not fabricated empty",
      is_error
        (turn_lifecycle_event_gate
           (drop_field (("type", J.String "turn_started") :: started_fields)
           "turn_id"))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "task_started") :: started_fields)
                 "turn_id" (J.Number "1"))) );
    ( "turn started model_context_window nullable i64",
      is_ok
        (turn_lifecycle_event_gate
           (drop_field (("type", J.String "turn_started") :: started_fields)
           "model_context_window"))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_started") :: started_fields)
                 "model_context_window" (J.String "200k")))
      && is_ok
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_started") :: started_fields)
                 "model_context_window" J.Null)) );
    ( "turn started collaboration mode near-miss is not default",
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "turn_started") :: started_fields)
              "collaboration_mode_kind" (J.String "plann")))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_started") :: started_fields)
                 "collaboration_mode_kind" (J.Number "1"))) );
    ( "turn started optional fields wrong type not cleared",
      is_error
        (gate "turn_started"
           (started_fields @ [ ("started_at", J.String "now") ]))
      && is_error
           (gate "turn_started"
              (started_fields @ [ ("trace_id", J.Number "1") ]))
      && is_error
           (gate "turn_started"
              (started_fields @ [ ("client_turn_id", J.Bool true) ])) );
    ( "turn attribution identity is not fabricated",
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "turn_started") :: started_fields)
              "turn_attribution"
              (drop_field attribution_fields "turn_id")))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_started") :: started_fields)
                 "turn_attribution" (J.String "turn-1"))) );
    ( "turn attribution nullable fields wrong type strict",
      (* round 67 correction: turn_trigger is a required Option
         upstream (no serde default), so absence errors *)
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "turn_started") :: started_fields)
              "turn_attribution" (drop_field attribution_fields "turn_trigger")))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_started") :: started_fields)
                 "turn_attribution"
                 (replace_field attribution_fields "parent_turn_id"
                    (J.Number "1")))) );
    ( "turn attribution agent path is validated",
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "turn_started") :: started_fields)
              "turn_attribution"
              (replace_field attribution_fields "initiating_agent_path"
                 (J.String "worker_1"))))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_started") :: started_fields)
                 "turn_attribution"
                 (replace_field attribution_fields "initiating_agent_path"
                    (J.String "/root/Worker"))))
      && is_ok
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_started") :: started_fields)
                 "turn_attribution"
                 (replace_field attribution_fields "initiating_agent_path"
                    (J.String "/morpheus")))) );
    ( "turn complete turn_id and last message strict",
      is_error
        (turn_lifecycle_event_gate
           (drop_field (("type", J.String "turn_complete") :: complete_fields)
           "turn_id"))
      && is_ok
           (turn_lifecycle_event_gate
              (drop_field (("type", J.String "task_complete") :: complete_fields)
              "last_agent_message"))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_complete") :: complete_fields)
                 "last_agent_message" (J.Number "1"))) );
    ( "turn complete nested error is not fabricated",
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "turn_complete") :: complete_fields)
              "error" (obj [ ("codex_error_info", J.Null) ])))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_complete") :: complete_fields)
                 "error" (J.String "boom"))) );
    ( "turn complete timestamps wrong type not cleared",
      is_error
        (gate "turn_complete"
           (complete_fields @ [ ("started_at", J.String "then") ]))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_complete") :: complete_fields)
                 "duration_ms" (J.Number "1.5")))
      && is_error
           (gate "turn_complete"
              (complete_fields @ [ ("root_turn_id", J.Number "1") ])) );
    ( "turn aborted reason near-miss is not interrupted",
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "turn_aborted") :: aborted_fields)
              "reason" (J.String "budget_limit")))
      && is_error
           (turn_lifecycle_event_gate
              (drop_field (("type", J.String "turn_aborted") :: aborted_fields)
              "reason"))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_aborted") :: aborted_fields)
                 "reason" J.Null)) );
    ( "turn aborted turn_id nullable wrong type strict",
      is_ok
        (turn_lifecycle_event_gate
           (drop_field (("type", J.String "turn_aborted") :: aborted_fields)
           "turn_id"))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_aborted") :: aborted_fields)
                 "turn_id" (J.Number "1")))
      && is_ok
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "turn_aborted") :: aborted_fields)
                 "turn_id" J.Null)) );
    ( "turn aborted nested error and duration strict",
      is_error
        (gate "turn_aborted"
           (aborted_fields @ [ ("error", obj [ ("message", J.Number "1") ]) ]))
      && is_error
           (gate "turn_aborted"
              (aborted_fields @ [ ("completed_at", J.Bool false) ])) );
    ( "token count info and rate limits nullable strict",
      is_ok (gate "token_count" [ ("rate_limits", J.Null) ])
      && is_ok (gate "token_count" [ ("info", J.Null) ])
      && is_ok (gate "token_count" [ ("info", J.Null); ("rate_limits", J.Null) ])
      && is_error
           (gate "token_count"
              [ ("info", J.String "lots"); ("rate_limits", J.Null) ]) );
    ( "token usage counts are not fabricated zero",
      is_error
        (turn_lifecycle_event_gate
           (nested token_count_fields "info" info_fields "total_token_usage"
              (drop_field usage_fields "total_tokens")))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "info" info_fields "last_token_usage"
                 (replace_field usage_fields "input_tokens" (J.String "100"))))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "info" info_fields "total_token_usage"
                 (replace_field usage_fields "output_tokens" (J.Number "1.5")))) );
    ( "token usage cache write wrong type not zeroed",
      is_error
        (turn_lifecycle_event_gate
           (nested token_count_fields "info" info_fields "total_token_usage"
              (obj (usage_fields @ [ ("cache_write_input_tokens", J.String "3") ]))))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "info" info_fields "total_token_usage"
                 (obj
                    (usage_fields
                    @ [ ("codex_rollout_budget_units", J.String "3") ])))) );
    ( "token usage info window nullable strict",
      is_ok
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "token_count") :: token_count_fields)
              "info" (drop_field info_fields "model_context_window")))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "token_count") :: token_count_fields)
                 "info"
                 (obj
                    (info_fields
                    @ [ ("last_usage_includes_reasoning", J.String "yes") ]))))
      && is_error
           (turn_lifecycle_event_gate
              (replace_field (("type", J.String "token_count") :: token_count_fields)
                 "info" (drop_field info_fields "last_token_usage"))) );
    ( "rate limit identity nullable wrong type strict",
      is_ok
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "token_count") :: token_count_fields)
              "rate_limits" (drop_field rate_limit_fields "limit_id")))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields
                 "limit_name" (J.Number "1")))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields
                 "spend_control_reached" (J.String "no"))) );
    ( "rate limit window percent is not fabricated zero",
      is_error
        (turn_lifecycle_event_gate
           (nested token_count_fields "rate_limits" rate_limit_fields "primary"
              (drop_field window_fields "used_percent")))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields "primary"
                 (replace_field window_fields "used_percent" (J.String "42"))))
      && is_ok
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields "primary"
                 (drop_field window_fields "resets_at"))) );
    ( "rate limit credits booleans not fabricated false",
      is_error
        (turn_lifecycle_event_gate
           (nested token_count_fields "rate_limits" rate_limit_fields "credits"
              (obj
                 [
                   ("unlimited", J.Bool false); ("balance", J.Null);
                 ])))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields "credits"
                 (obj
                    [
                      ("has_credits", J.String "yes");
                      ("unlimited", J.Bool false);
                      ("balance", J.Null);
                    ]))) );
    ( "spend control limit fields strict",
      is_error
        (turn_lifecycle_event_gate
           (nested token_count_fields "rate_limits" rate_limit_fields
              "individual_limit"
              (obj
                 [
                   ("unit", J.String "eur");
                   ("limit", J.String "100");
                   ("used", J.String "3");
                   ("remaining_percent", J.Number "97");
                   ("resets_at", J.Number "1700000000");
                 ])))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields
                 "individual_limit"
                 (obj
                    [
                      ("limit", J.String "100");
                      ("used", J.String "3");
                      ("remaining_percent", J.Number "2147483648");
                      ("resets_at", J.Number "1700000000");
                    ])))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields
                 "individual_limit"
                 (obj
                    [
                      ("used", J.String "3");
                      ("remaining_percent", J.Number "97");
                      ("resets_at", J.Number "1700000000");
                    ]))) );
    ( "rate limit reached type near-miss not cleared",
      is_error
        (turn_lifecycle_event_gate
           (nested token_count_fields "rate_limits" rate_limit_fields
              "rate_limit_reached_type" (J.String "rate_limit_reachedd")))
      && is_error
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields
                 "plan_type" (J.Number "1"))) );
    ( "turn lifecycle duplicate known field is rejected",
      is_error
        (gate "turn_aborted" (aborted_fields @ [ ("reason", J.String "replaced") ]))
      && is_error
           (gate "token_count"
              (token_count_fields @ [ ("info", J.Null) ]))
      && is_error
           (gate "warning"
              [ ("message", J.String "a"); ("message", J.String "b") ]) );
    ( "turn lifecycle upstream defaults control",
      is_ok (gate "error" [ ("message", J.String "boom") ])
      && is_ok
           (gate "error"
              [
                ("message", J.String "boom");
                ("codex_error_info", J.String "some_future_tag");
              ])
      && is_ok
           (gate "turn_started"
              [
                ("turn_id", J.String "turn-1");
                ("model_context_window", J.Null);
              ])
      && is_ok
           (gate "turn_started"
              [
                ("turn_id", J.String "turn-1");
                ("model_context_window", J.Null);
                ("collaboration_mode_kind", J.String "code");
              ])
      && is_ok
           (turn_lifecycle_event_gate
              (nested token_count_fields "rate_limits" rate_limit_fields
                 "plan_type" (J.String "some_future_plan")) ) );
    ( "turn lifecycle gate subpath triggers strict path",
      is_error
        (turn_lifecycle_event_gate
           (replace_field (("type", J.String "turn_aborted") :: aborted_fields)
              "reason" (J.String "budget_limit")))
      && is_ok (gate "turn_started" started_fields)
      && is_ok (gate "turn_complete" complete_fields)
      && is_ok (gate "token_count" token_count_fields)
      && List.length wiring_registry = 8 );
  ]

let check_count = List.length checks
