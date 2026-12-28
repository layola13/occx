(* Protocol round 57: adversarial negative probes over the
   item / hook event wire (item_started / item_completed /
   hook_started / hook_completed, with the nested TurnItem
   and HookRunSummary payloads), continuing rounds 48-56.
   Primary occurrence census is complete; each probe is a
   wire that necessarily violates an upstream serde
   constraint (protocol.rs ItemStartedEvent,
   ItemCompletedEvent, HookStartedEvent, HookCompletedEvent,
   HookRunSummary, HookOutputEntry; items.rs TurnItem and
   the Plan / Reasoning / ImageView / ImageGeneration /
   EnteredReviewMode / ExitedReviewMode / FileChange /
   McpToolCall / ContextCompaction item structs) and
   asserts interception on the main path
   (event_msg_of_json, reached from rollout replay) or the
   gate sub-path, never a fail-open default: a missing
   thread / turn identity must not be fabricated empty, a
   missing or unknown nested item must not degrade to a
   fabricated ContextCompaction, a malformed nested item
   field must not be dropped, cleared or zeroed, a
   negative content_token_count (u64 upstream) must not
   pass, and a duplicate known field must not let the
   first spelling win. Controls pin the upstream defaults
   that do exist (Option fields missing-as-None -- this
   also corrects the rounds 52-54 required-but-nullable
   overshoot for the hook turn_id and the run
   status_message / completed_at / duration_ms, registered
   in round 55; completed_at_ms serde default 0 for old
   rollouts; content_token_count / started_at_ms serde
   default; Reasoning raw_content serde default; hook
   source serde default Unknown; builtin serde(skip);
   unknown extra fields ignored, no deny_unknown_fields)
   so strictness does not overshoot. Registered
   divergence, not probed: thread_id is a UUID upstream
   (ThreadId deserialize parses a UUID) but the occx wire
   carries it as a plain string and established fixtures
   use non-UUID ids, so only presence / type is asserted.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg_of_json arm, rollout replay *)
  | Gate_connected_round57

let wiring_registry =
  [
    ("item_started_event_of_json_result", Reached_inside_protocol);
    ("item_completed_event_of_json_result", Reached_inside_protocol);
    ("hook_started_event_of_json_result", Reached_inside_protocol);
    ("hook_completed_event_of_json_result", Reached_inside_protocol);
    ("turn_item_of_json", Reached_inside_protocol);
    ("hook_run_summary_of_json", Reached_inside_protocol);
    ("item_hook_event_gate", Gate_connected_round57);
  ]

(* Gate sub-path: an item / hook event off the wire is only
   honoured when it parses strictly end to end. *)
let item_hook_event_gate json = Proto.event_msg_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let replace_field fields key value =
  obj (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)

let drop_field fields key = obj (List.filter (fun (k, _) -> k <> key) fields)
let event tag fields = obj (("type", J.String tag) :: fields)
let gate tag fields = item_hook_event_gate (event tag fields)
let strings xs = J.Array (List.map (fun s -> J.String s) xs)

let plan_item_fields =
  [ ("type", J.String "Plan"); ("id", J.String "item-1"); ("text", J.String "do it") ]

let started_fields =
  [
    ("thread_id", J.String "thread-1");
    ("turn_id", J.String "turn-1");
    ("item", obj plan_item_fields);
    ("started_at_ms", J.Number "1000");
  ]

let completed_fields =
  [
    ("thread_id", J.String "thread-1");
    ("turn_id", J.String "turn-1");
    ("item", obj plan_item_fields);
    ("content_token_count", J.Number "42");
    ("started_at_ms", J.Number "1000");
    ("completed_at_ms", J.Number "2000");
  ]

let hook_run_fields =
  [
    ("id", J.String "hook-1");
    ("event_name", J.String "pre_tool_use");
    ("handler_type", J.String "command");
    ("execution_mode", J.String "sync");
    ("scope", J.String "thread");
    ("source_path", J.String "/work/hooks.json");
    ("source", J.String "project");
    ("display_order", J.Number "0");
    ("status", J.String "blocked");
    ("status_message", J.Null);
    ("started_at", J.Number "10");
    ("completed_at", J.Number "11");
    ("duration_ms", J.Number "1000");
    ( "entries",
      J.Array [ obj [ ("kind", J.String "stop"); ("text", J.String "halt") ] ] );
  ]

let hook_fields =
  [ ("turn_id", J.String "turn-1"); ("run", obj hook_run_fields) ]

let checks =
  [
    ( "item started identity is not fabricated empty",
      is_error
        (item_hook_event_gate
           (drop_field (("type", J.String "item_started") :: started_fields)
              "thread_id"))
      && is_error
           (item_hook_event_gate
              (replace_field (("type", J.String "item_started") :: started_fields)
                 "turn_id" (J.Number "1")))
      && is_error (gate "item_started" (List.tl started_fields)) );
    ( "item started nested item is not fabricated",
      is_error
        (item_hook_event_gate
           (drop_field (("type", J.String "item_started") :: started_fields)
              "item"))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) -> if k = "item" then (k, J.String "x") else (k, v))
                 started_fields))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     (k, obj [ ("type", J.String "Bogus"); ("id", J.String "x") ])
                   else (k, v))
                 started_fields))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then (k, obj [ ("id", J.String "x") ])
                   else (k, v))
                 started_fields)) );
    ( "item started timestamp strict",
      is_error
        (item_hook_event_gate
           (drop_field (("type", J.String "item_started") :: started_fields)
              "started_at_ms"))
      && is_error
           (item_hook_event_gate
              (replace_field (("type", J.String "item_started") :: started_fields)
                 "started_at_ms" (J.String "1000")))
      && is_error
           (item_hook_event_gate
              (replace_field (("type", J.String "item_started") :: started_fields)
                 "started_at_ms" (J.Number "1.5")))
      && is_error
           (item_hook_event_gate
              (replace_field (("type", J.String "item_started") :: started_fields)
                 "started_at_ms" J.Null)) );
    ( "item completed identity is not fabricated empty",
      is_error
        (item_hook_event_gate
           (drop_field (("type", J.String "item_completed") :: completed_fields)
              "thread_id"))
      && is_error
           (item_hook_event_gate
              (replace_field
                 (("type", J.String "item_completed") :: completed_fields)
                 "turn_id" J.Null))
      && is_error
           (item_hook_event_gate
              (drop_field (("type", J.String "item_completed") :: completed_fields)
                 "item")) );
    ( "item completed timestamp wrong type not zeroed",
      is_error
        (item_hook_event_gate
           (replace_field (("type", J.String "item_completed") :: completed_fields)
              "completed_at_ms" (J.String "2000")))
      && is_error
           (item_hook_event_gate
              (replace_field (("type", J.String "item_completed") :: completed_fields)
                 "completed_at_ms" (J.Number "2.5")))
      && is_error
           (item_hook_event_gate
              (replace_field (("type", J.String "item_completed") :: completed_fields)
                 "completed_at_ms" J.Null)) );
    ( "item completed token count u64 and start strict",
      is_error
        (item_hook_event_gate
           (replace_field (("type", J.String "item_completed") :: completed_fields)
              "content_token_count" (J.Number "-1")))
      && is_error
           (item_hook_event_gate
              (replace_field
                 (("type", J.String "item_completed") :: completed_fields)
                 "content_token_count" (J.String "42")))
      && is_error
           (item_hook_event_gate
              (replace_field
                 (("type", J.String "item_completed") :: completed_fields)
                 "started_at_ms" (J.Bool true))) );
    ( "plan item identity and text required",
      is_error
        (gate "item_started"
           (List.map
              (fun (k, v) ->
                if k = "item" then (k, drop_field plan_item_fields "text")
                else (k, v))
              started_fields))
      && is_error
           (gate "item_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     (k, replace_field plan_item_fields "id" (J.Number "1"))
                   else (k, v))
                 completed_fields)) );
    ( "reasoning item summary and raw strict",
      is_error
        (gate "item_started"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  ( k,
                    obj
                      [ ("type", J.String "Reasoning"); ("id", J.String "r1") ] )
                else (k, v))
              started_fields))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "Reasoning");
                           ("id", J.String "r1");
                           ("summary_text", J.Array [ J.Number "1" ]);
                         ] )
                   else (k, v))
                 started_fields))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "Reasoning");
                           ("id", J.String "r1");
                           ("summary_text", strings [ "s" ]);
                           ("raw_content", J.String "raw");
                         ] )
                   else (k, v))
                 started_fields)) );
    ( "context compaction item identity required",
      is_error
        (gate "item_completed"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  (k, obj [ ("type", J.String "ContextCompaction") ])
                else (k, v))
              completed_fields))
      && is_ok
           (gate "item_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "ContextCompaction");
                           ("id", J.String "c1");
                         ] )
                   else (k, v))
                 completed_fields)) );
    ( "image view item path and environment strict",
      is_error
        (gate "item_started"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  (k, obj [ ("type", J.String "ImageView"); ("id", J.String "v1") ])
                else (k, v))
              started_fields))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "ImageView");
                           ("id", J.String "v1");
                           ("path", J.String "file:///work/a.png");
                           ("environment_id", J.Number "1");
                         ] )
                   else (k, v))
                 started_fields)) );
    ( "image generation item status result strict",
      is_error
        (gate "item_completed"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  ( k,
                    obj
                      [
                        ("type", J.String "ImageGeneration");
                        ("id", J.String "g1");
                        ("result", J.String "data");
                      ] )
                else (k, v))
              completed_fields))
      && is_error
           (gate "item_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "ImageGeneration");
                           ("id", J.String "g1");
                           ("status", J.String "completed");
                           ("revised_prompt", J.Number "1");
                           ("result", J.String "data");
                         ] )
                   else (k, v))
                 completed_fields)) );
    ( "review mode items identity and output strict",
      is_error
        (gate "item_completed"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  ( k,
                    obj
                      [
                        ("type", J.String "ExitedReviewMode");
                        ("review_output", J.Null);
                      ] )
                else (k, v))
              completed_fields))
      && is_error
           (gate "item_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "ExitedReviewMode");
                           ("id", J.String "x1");
                           ("review_output", J.String "done");
                         ] )
                   else (k, v))
                 completed_fields))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "EnteredReviewMode");
                           ("target", obj [ ("type", J.String "uncommittedChanges") ]);
                           ("user_facing_hint", J.String "review");
                         ] )
                   else (k, v))
                 started_fields)) );
    ( "file change item identity and changes strict",
      is_error
        (gate "item_completed"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  (k, obj [ ("type", J.String "FileChange"); ("id", J.String "f1") ])
                else (k, v))
              completed_fields))
      && is_error
           (gate "item_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "FileChange");
                           ("id", J.String "f1");
                           ( "changes",
                             obj [ ("/work/a.txt", J.String "bogus") ] );
                         ] )
                   else (k, v))
                 completed_fields)) );
    ( "file change item status and flags strict",
      is_error
        (gate "item_completed"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  ( k,
                    obj
                      [
                        ("type", J.String "FileChange");
                        ("id", J.String "f1");
                        ("changes", obj []);
                        ("status", J.String "complete");
                      ] )
                else (k, v))
              completed_fields))
      && is_error
           (gate "item_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "FileChange");
                           ("id", J.String "f1");
                           ("changes", obj []);
                           ("auto_approved", J.String "yes");
                           ("stdout", J.Number "1");
                         ] )
                   else (k, v))
                 completed_fields)) );
    ( "mcp tool call item identity arguments required",
      is_error
        (gate "item_started"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  ( k,
                    obj
                      [
                        ("type", J.String "McpToolCall");
                        ("id", J.String "m1");
                        ("tool", J.String "search");
                        ("arguments", obj []);
                        ("status", J.String "inProgress");
                      ] )
                else (k, v))
              started_fields))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "McpToolCall");
                           ("id", J.String "m1");
                           ("server", J.String "srv");
                           ("tool", J.String "search");
                           ("status", J.String "inProgress");
                         ] )
                   else (k, v))
                 started_fields)) );
    ( "mcp tool call item status error hint strict",
      is_error
        (gate "item_completed"
           (List.map
              (fun (k, v) ->
                if k = "item" then
                  ( k,
                    obj
                      [
                        ("type", J.String "McpToolCall");
                        ("id", J.String "m1");
                        ("server", J.String "srv");
                        ("tool", J.String "search");
                        ("arguments", obj []);
                        ("status", J.String "done");
                      ] )
                else (k, v))
              completed_fields))
      && is_error
           (gate "item_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "McpToolCall");
                           ("id", J.String "m1");
                           ("server", J.String "srv");
                           ("tool", J.String "search");
                           ("arguments", obj []);
                           ("status", J.String "failed");
                           ("error", obj []);
                           ("readOnlyHint", J.String "yes");
                         ] )
                   else (k, v))
              completed_fields)) );
    ( "hook started turn id option missing as none",
      is_ok (gate "hook_started" [ ("run", obj hook_run_fields) ])
      && is_ok
           (gate "hook_started"
              [ ("turn_id", J.Null); ("run", obj hook_run_fields) ])
      && is_error
           (gate "hook_started"
              [ ("turn_id", J.Number "1"); ("run", obj hook_run_fields) ]) );
    ( "hook completed turn id option and run required",
      is_ok (gate "hook_completed" [ ("run", obj hook_run_fields) ])
      && is_error (gate "hook_completed" [ ("turn_id", J.String "turn-1") ])
      && is_error
           (gate "hook_completed"
              [ ("turn_id", J.Bool true); ("run", obj hook_run_fields) ]) );
    ( "hook run option fields missing as none",
      is_ok
        (gate "hook_started"
           [
             ( "run",
               drop_field
                 (List.filter
                    (fun (k, _) ->
                      k <> "status_message" && k <> "completed_at"
                      && k <> "duration_ms")
                    hook_run_fields)
                 "never" );
           ])
      && is_ok (gate "hook_completed" hook_fields) );
    ( "hook run option wrong types still rejected",
      is_error
        (gate "hook_started"
           (List.map
              (fun (k, v) ->
                if k = "run" then
                  (k, replace_field hook_run_fields "status_message" (J.Number "1"))
                else (k, v))
              hook_fields))
      && is_error
           (gate "hook_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "run" then
                     (k, replace_field hook_run_fields "duration_ms" (J.Number "1.5"))
                   else (k, v))
                 hook_fields)) );
    ( "item duplicate known field is rejected",
      is_error (gate "item_started" (started_fields @ [ ("turn_id", J.String "t2") ]))
      && is_error
           (gate "item_completed"
              (completed_fields @ [ ("completed_at_ms", J.Number "3000") ]))
      && is_error
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     (k, obj (plan_item_fields @ [ ("text", J.String "again") ]))
                   else (k, v))
                 started_fields)) );
    ( "hook duplicate known field is rejected",
      is_error (gate "hook_started" (hook_fields @ [ ("turn_id", J.String "t2") ]))
      && is_error
           (gate "hook_completed"
              (List.map
                 (fun (k, v) ->
                   if k = "run" then
                     (k, obj (hook_run_fields @ [ ("status", J.String "failed") ]))
                   else (k, v))
                 hook_fields))
      && is_error
           (gate "hook_started"
              (List.map
                 (fun (k, v) ->
                   if k = "run" then
                     ( k,
                       replace_field hook_run_fields "entries"
                         (J.Array
                            [
                              obj
                                [
                                  ("kind", J.String "stop");
                                  ("kind", J.String "error");
                                  ("text", J.String "halt");
                                ];
                            ]) )
                   else (k, v))
                 hook_fields)) );
    ( "item hook upstream defaults control",
      is_ok (gate "item_started" started_fields)
      && is_ok
           (item_hook_event_gate
              (drop_field (("type", J.String "item_completed") :: completed_fields)
                 "completed_at_ms"))
      && is_ok
           (gate "item_completed"
              [
                ("thread_id", J.String "thread-1");
                ("turn_id", J.String "turn-1");
                ("item", obj plan_item_fields);
              ])
      && is_ok
           (gate "item_started"
              (List.map
                 (fun (k, v) ->
                   if k = "item" then
                     ( k,
                       obj
                         [
                           ("type", J.String "Reasoning");
                           ("id", J.String "r1");
                           ("summary_text", strings [ "s" ]);
                         ] )
                   else (k, v))
                 started_fields)) );
    ( "item hook unknown extra and skipped fields control",
      is_ok (gate "item_started" (started_fields @ [ ("future_field", J.Number "1") ]))
      && is_ok
           (gate "hook_started"
              (List.map
                 (fun (k, v) ->
                   if k = "run" then
                     ( k,
                       obj
                         (List.filter (fun (k2, _) -> k2 <> "source") hook_run_fields
                          @ [ ("builtin", J.Bool true) ]) )
                   else (k, v))
                 hook_fields))
      && is_ok (gate "hook_completed" hook_fields) );
    ( "item hook gate subpath triggers strict path",
      is_error
        (item_hook_event_gate
           (drop_field (("type", J.String "item_started") :: started_fields)
              "thread_id"))
      && is_ok (gate "item_started" started_fields)
      && is_ok (gate "item_completed" completed_fields)
      && is_ok (gate "hook_started" hook_fields)
      && List.length wiring_registry = 7 );
  ]

let check_count = List.length checks
