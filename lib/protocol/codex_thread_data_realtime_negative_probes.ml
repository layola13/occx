(* Protocol round 82: adversarial negative probes over the
   app-server thread-data / realtime-history / mappers /
   serde-helpers wire surface (protocol/v2/thread_data.rs,
   protocol/v2/realtime_history.rs, protocol/mappers.rs,
   protocol/serde_helpers.rs; decoders in
   Codex_thread_data_realtime_mappers).  Primary occurrence
   census is complete; rounds 75-81 closed the envelope, v2
   payload, app-server wire, exec/policy/MCP wire, item/plugin
   wire, thread/turn wire and absent-wire surfaces, but the
   round-19 ThreadCompatibility / Turn / TurnError decoders
   were only exercised by positive pins, so a forged wire was
   honoured: duplicate known fields read first-wins although
   serde derive rejects them, wrong-typed scalars degraded to
   defaults (ephemeral "yes" read false, createdAt "10" read
   0, itemsView/status/historyMode near-misses read
   Full/completed-verbatim/legacy), Option fields were
   type-blind (model 7, daybreakEnabled "yes", recencyAt 1.5
   all read None), forged provenance was honoured (source
   {"custom":123} / 123 / null read Unknown, status
   {"type":"bogus"} carried verbatim, reasoningEffort ""
   accepted), nested section/gitInfo/environments shapes were
   unvalidated (missing section name read "", git sha 7 read
   None), turn items accepted any JSON, misalignment steer
   without a message read "", codexErrorInfo 7 was carried,
   deserialize_empty_path_as_none read 7 as None,
   deserialize_double_option read an absent field as
   Some None (explicit-null state) instead of None, and the
   realtime-history params/entry/response had no decode path
   at all.  Conversely every Option field was
   required-present although serde reads an absent Option as
   None, so a valid minimal Thread/Turn/TurnError wire was
   rejected.  Each probe is a wire that necessarily violates
   an upstream serde constraint (or a control pinning an
   upstream default / degradation) and asserts interception
   on the main decode path of each codec, plus the gate
   sub-path.  Controls pin upstream semantics: no
   deny_unknown_fields on these structs (unknown and
   duplicate-unknown fields ignored), Option fields absent
   or null are None, serde defaults fill (environments,
   section, sectionEnteredAt, projectId, historyMode legacy,
   itemsView full, additionalDetails, misalignment),
   SessionSource serde(other) reads unknown strings and
   unknown single-key objects as Unknown, ThreadSource
   feature passthrough keeps unknown spellings,
   ReasoningEffort custom strings are accepted, CodexErrorInfo
   Other accepts forged strings/objects, and empty-path /
   double-option three-state semantics.  Registered
   divergences, not probed as upstream-accept: ThreadItem
   payload variants beyond the round-79 codec shapes are
   carried verbatim beyond the envelope (known type tag,
   startedAtMs/completedAtMs), CodexErrorInfo known-variant
   object contents are carried verbatim (Other fallback),
   u64 fields above i64::MAX are rejected (int64
   representation), and LegacyAppPathString cwd/path spellings
   are preserved without host interpretation.  ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module M = Codex_thread_data_realtime_mappers

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* thread-data/realtime decoders *)
  | Gate_connected_round82

let wiring_registry =
  [
    ("thread_of_json_compat", Reached_inside_protocol);
    ("turn_of_json", Reached_inside_protocol);
    ("turn_error_of_json", Reached_inside_protocol);
    ("misalignment_of_json_result", Reached_inside_protocol);
    ("session_source_of_json_result", Reached_inside_protocol);
    ("thread_history_mode_of_json", Reached_inside_protocol);
    ("thread_source_of_json", Reached_inside_protocol);
    ("turn_items_view_of_string", Reached_inside_protocol);
    ("deserialize_empty_path_as_none_result",
     Reached_inside_protocol);
    ("deserialize_double_option_result", Reached_inside_protocol);
    ("realtime_list_params_of_json", Reached_inside_protocol);
    ("realtime_entry_of_json", Reached_inside_protocol);
    ("realtime_list_response_of_json", Reached_inside_protocol);
    ("realtime_order_of_string", Reached_inside_protocol);
    ("realtime_coverage_of_string", Reached_inside_protocol);
    ("thread_data_gate", Gate_connected_round82);
  ]

(* Gate sub-path: a thread off the wire is only honoured
   (source / status / ephemeral provenance) when it parses
   strictly end to end. *)
let thread_data_gate json = M.thread_of_json_compat json

(* ---- strict-decode adapters (main decode paths) ---- *)

let session_result json = M.session_source_of_json_result json
let misalignment_result json = M.misalignment_of_json_result json
let empty_path_result json =
  M.deserialize_empty_path_as_none_result json

let double_option_result fields key =
  M.deserialize_double_option_result fields key (fun value ->
      match value with
      | J.String s -> Ok s
      | _ -> Error "expected string")

let realtime_params_result json =
  match M.realtime_list_params_of_json json with
  | Ok _ -> Ok ()
  | Error e -> Error e

let realtime_entry_result json =
  match M.realtime_entry_of_json json with
  | Ok _ -> Ok ()
  | Error e -> Error e

let realtime_response_result json =
  match M.realtime_list_response_of_json json with
  | Ok _ -> Ok ()
  | Error e -> Error e

(* ---- fixtures ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let set_field key value = function
  | J.Object fields ->
      J.Object
        ((key, value)
         :: List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

let drop_field key = function
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

let minimal_thread =
  parse
    {|{"id":"t1","sessionId":"s1","preview":"hi","ephemeral":false,"modelProvider":"openai","createdAt":10,"updatedAt":11,"status":{"type":"idle"},"cwd":"/tmp","cliVersion":"0.1","source":"cli","turns":[]}|}

let full_thread =
  parse
    {|{"id":"t1","environments":[{"environmentId":"e1","cwd":"/tmp","runtimeWorkspaceRoots":["/tmp","/work"]}],"extra":{},"sessionId":"s1","forkedFromId":null,"attachedToThreadId":null,"parentThreadId":"p1","preview":"hi","ephemeral":true,"section":{"id":"sec1","name":"Work","appearance":{"icon":null,"color":"red"}},"sectionEnteredAt":9,"projectId":"proj1","historyMode":"paginated","modelProvider":"openai","model":"gpt-5","reasoningEffort":"high","createdAt":10,"updatedAt":11,"recencyAt":12,"status":{"type":"active","activeFlags":["waitingOnApproval"]},"path":"/tmp/t1.jsonl","cwd":"/tmp","cliVersion":"0.1","originator":"codex_cli_rs","source":{"subAgent":"review"},"canAcceptDirectInput":true,"threadSource":"user","agentNickname":"nick","agentRole":"worker","gitInfo":{"sha":"abc","branch":"main","originUrl":null},"name":"Title","daybreakEnabled":false,"daybreakProgramPropagationEnrolled":null,"turns":[{"id":"turn1","clientTurnId":null,"rootTurnId":"turn1","items":[{"type":"userMessage","id":"i1","content":[]}],"itemsView":"summary","status":"completed","error":null,"startedAt":10,"completedAt":11,"durationMs":1000}]}|}

let thread_with key value = set_field key value minimal_thread
let thread_without key = drop_field key minimal_thread

let minimal_turn =
  parse {|{"id":"turn1","items":[],"status":"completed"}|}

let turn_with key value = set_field key value minimal_turn

let failed_turn_error =
  parse
    {|{"message":"boom","codexErrorInfo":"rateLimitExceeded","additionalDetails":"retry later","misalignment":{"errorType":"policy","detailedExplanation":"why","steer":{"message":"do this instead"},"reviewTarget":"target1"}}|}

let realtime_params =
  parse
    {|{"threadId":"t1","sessionId":"s1","fromObservedAtMs":100,"toObservedAtMs":200,"order":"position","afterPosition":3,"eventId":"ev1","cursor":"c1","limit":50,"snapshotEnd":99,"requiredThroughPosition":42}|}

let realtime_item =
  parse
    {|{"id":"ri1","realtimeSessionId":"rs1","observedAtMs":150,"type":"transcriptSegment","role":"user","text":"hello"}|}

let realtime_entry =
  J.Object [ ("position", J.int 7); ("item", realtime_item) ]

let realtime_response =
  J.Object
    [
      ("data", J.Array [ realtime_entry ]);
      ("nextCursor", J.String "c2");
      ("snapshotEnd", J.int 99);
      ("projectedThroughItemIndex", J.int 42);
      ("coverage", J.String "ready");
    ]

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid full thread turn error and realtime wires",
      is_ok (M.thread_of_json_compat full_thread)
      && is_ok (M.turn_of_json minimal_turn)
      && is_ok (M.turn_error_of_json failed_turn_error)
      && is_ok (realtime_params_result realtime_params)
      && is_ok (realtime_entry_result realtime_entry)
      && is_ok (realtime_response_result realtime_response) );
    ( "absent option fields are none and defaults fill",
      (match M.thread_of_json_compat minimal_thread with
       | Ok thread ->
           thread.M.th_history_mode
           = Codex_protocol_types.History_legacy
           && thread.M.th_project_id = None
           && thread.M.th_section = None
           && thread.M.th_model = None
           && thread.M.th_git_info = None
       | Error _ -> false)
      && (match M.turn_of_json minimal_turn with
          | Ok turn ->
              turn.M.tu_items_view = M.Full
              && turn.M.tu_error = None
              && turn.M.tu_started_at = None
          | Error _ -> false)
      && is_ok
           (M.turn_error_of_json (parse {|{"message":"boom"}|}))
      && is_ok
           (realtime_params_result (parse {|{"threadId":"t1"}|}))
      && is_ok
           (M.thread_of_json_compat
              (thread_with "turns"
                 (J.Array
                    [ parse
                        {|{"id":"u","items":[],"status":"inProgress"}|}
                    ]))) );
    ( "unknown and duplicate unknown fields ignored",
      is_ok
        (M.thread_of_json_compat
           (parse
              {|{"id":"t1","sessionId":"s1","preview":"hi","ephemeral":false,"modelProvider":"openai","createdAt":10,"updatedAt":11,"status":{"type":"idle","future":1},"cwd":"/tmp","cliVersion":"0.1","source":"cli","turns":[],"futureField":1,"futureField":2}|}))
      && is_ok
           (M.turn_of_json
              (parse
                 {|{"id":"u","items":[],"status":"completed","future":true,"future":false}|}))
      && is_ok
           (M.thread_of_json_compat
              (thread_with "extra"
                 (parse {|{"future":1,"future":2}|}))) );
    ( "serde other and passthrough degradations",
      session_result (parse {|"someFutureSource"|})
      = Ok M.Ss_unknown
      && session_result (parse {|{"futureVariant":{"x":1}}|})
         = Ok M.Ss_unknown
      && session_result (parse {|{"custom":"my-client"}|})
         = Ok (M.Ss_custom "my-client")
      && M.thread_source_of_json (parse {|"my_feature"|})
         = Some
             (Codex_protocol_types.Thread_feature "my_feature")
      && is_ok
           (M.thread_of_json_compat
              (thread_with "reasoningEffort"
                 (J.String "turbo-custom")))
      && is_ok
           (M.turn_error_of_json
              (parse
                 {|{"message":"m","codexErrorInfo":"futureError"}|}))
      && is_ok
           (M.turn_error_of_json
              (parse
                 {|{"message":"m","codexErrorInfo":{"futureError":{"x":1}}}|}))
      && is_ok
           (M.thread_of_json_compat
              (thread_with "cwd" (J.String "relative/path"))) );
    ( "serde helpers three state semantics",
      empty_path_result (parse {|""|}) = Ok None
      && empty_path_result (parse {|null|}) = Ok None
      && empty_path_result (parse {|"/tmp/x"|})
         = Ok (Some "/tmp/x")
      && double_option_result [] "k" = Ok None
      && double_option_result [ ("k", J.Null) ] "k"
         = Ok (Some None)
      && double_option_result [ ("k", J.String "v") ] "k"
         = Ok (Some (Some "v")) );
    ( "valid turn items and realtime item content",
      is_ok
        (M.turn_of_json
           (turn_with "items"
              (J.Array
                 [
                   parse
                     {|{"type":"agentMessage","id":"a1","text":"hi","startedAtMs":10,"completedAtMs":null}|};
                   parse
                     {|{"type":"contextCompaction","id":"c1"}|};
                 ])))
      && M.realtime_order_of_string "observedAt"
         = Some M.Observed_at
      && M.realtime_coverage_of_string "pending"
         = Some M.Pending );
    (* ---- adversarial: thread envelope ---- *)
    ( "thread duplicate known fields strict",
      is_error
        (M.thread_of_json_compat
           (parse
              {|{"id":"t1","id":"t2","sessionId":"s1","preview":"hi","ephemeral":false,"modelProvider":"openai","createdAt":10,"updatedAt":11,"status":{"type":"idle"},"cwd":"/tmp","cliVersion":"0.1","source":"cli","turns":[]}|}))
      && is_error
           (M.thread_of_json_compat
              (parse
                 {|{"id":"t1","sessionId":"s1","preview":"hi","ephemeral":false,"modelProvider":"openai","createdAt":10,"updatedAt":11,"status":{"type":"idle"},"cwd":"/tmp","cliVersion":"0.1","source":"cli","source":{"custom":"forged"},"turns":[]}|}))
      && is_error
           (M.thread_of_json_compat
              (thread_with "section"
                 (parse
                    {|{"id":"s","id":"s2","name":"Work"}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "gitInfo"
                 (parse {|{"sha":"a","sha":"b"}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "environments"
                 (J.Array
                    [
                      parse
                        {|{"environmentId":"e","environmentId":"e2","cwd":"/tmp","runtimeWorkspaceRoots":[]}|};
                    ]))) );
    ( "thread required fields null and wrong type strict",
      is_error (M.thread_of_json_compat (thread_with "id" J.Null))
      && is_error
           (M.thread_of_json_compat
              (thread_with "ephemeral" (J.String "yes")))
      && is_error
           (M.thread_of_json_compat
              (thread_with "createdAt" (parse {|10.5|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "updatedAt" (J.String "11")))
      && is_error
           (M.thread_of_json_compat
              (thread_with "preview" (J.int 7)))
      && is_error (M.thread_of_json_compat (thread_without "cwd"))
      && is_error
           (M.thread_of_json_compat (thread_without "turns"))
      && is_error (M.thread_of_json_compat (parse {|[]|}))
      && is_error (M.thread_of_json_compat (parse {|null|})) );
    ( "thread option fields wrong type strict",
      is_error
        (M.thread_of_json_compat (thread_with "model" (J.int 7)))
      && is_error
           (M.thread_of_json_compat
              (thread_with "daybreakEnabled" (J.String "yes")))
      && is_error
           (M.thread_of_json_compat
              (thread_with "recencyAt" (parse {|1.5|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "path" (J.Array [])))
      && is_error
           (M.thread_of_json_compat
              (thread_with "projectId" (J.int 7)))
      && is_error
           (M.thread_of_json_compat
              (thread_with "canAcceptDirectInput" (J.int 1)))
      && is_error
           (M.thread_of_json_compat
              (thread_with "sectionEnteredAt" (J.String "9"))) );
    ( "forged session source provenance strict",
      is_error (session_result (parse {|{"custom":123}|}))
      && is_error (session_result (parse {|{"subAgent":"bogus"}|}))
      && is_error (session_result (parse {|123|}))
      && is_error (session_result (parse {|null|}))
      && is_error
           (session_result
              (parse {|{"custom":"x","subAgent":"review"}|}))
      && is_error
           (M.thread_of_json_compat
              (thread_with "source" (parse {|{"custom":123}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "source" (J.int 7))) );
    ( "history mode and reasoning effort forged strict",
      is_error
        (M.thread_of_json_compat
           (thread_with "historyMode" (J.String "paginatedd")))
      && is_error
           (M.thread_of_json_compat
              (thread_with "historyMode" J.Null))
      && is_error
           (M.thread_of_json_compat
              (thread_with "historyMode" (J.int 7)))
      && is_error
           (M.thread_of_json_compat
              (thread_with "reasoningEffort" (J.String "")))
      && is_error
           (M.thread_of_json_compat
              (thread_with "reasoningEffort" (J.int 7)))
      && M.thread_history_mode_of_json (parse {|"Legacy"|})
         = None );
    ( "forged thread status strict",
      is_error
        (M.thread_of_json_compat
           (thread_with "status" (parse {|{"type":"active"}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "status"
                 (parse
                    {|{"type":"active","activeFlags":["waitingOnEverything"]}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "status" (parse {|{"type":"bogus"}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "status" (J.String "idle")))
      && is_error
           (M.thread_of_json_compat
              (thread_with "status" (parse {|{}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "status"
                 (parse
                    {|{"type":"idle","type":"systemError"}|}))) );
    ( "environments and extra forged strict",
      is_error
        (M.thread_of_json_compat
           (thread_with "environments" (parse {|{}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "environments"
                 (J.Array
                    [
                      parse
                        {|{"environmentId":"e","runtimeWorkspaceRoots":[]}|};
                    ])))
      && is_error
           (M.thread_of_json_compat
              (thread_with "environments"
                 (J.Array
                    [
                      parse
                        {|{"environmentId":"e","cwd":"/tmp","runtimeWorkspaceRoots":["/tmp",7]}|};
                    ])))
      && is_error
           (M.thread_of_json_compat
              (thread_with "environments"
                 (J.Array
                    [
                      parse
                        {|{"environmentId":null,"cwd":"/tmp","runtimeWorkspaceRoots":[]}|};
                    ])))
      && is_error
           (M.thread_of_json_compat (thread_with "extra" (J.int 7)))
      && is_error
           (M.thread_of_json_compat
              (thread_with "extra" (J.Array []))) );
    ( "section and git info forged strict",
      is_error
        (M.thread_of_json_compat
           (thread_with "section" (parse {|{"id":"s"}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "section"
                 (parse
                    {|{"id":"s","name":"Work","appearance":{"icon":7}}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "section" (J.String "Work")))
      && is_error
           (M.thread_of_json_compat
              (thread_with "gitInfo" (parse {|{"sha":7}|})))
      && is_error
           (M.thread_of_json_compat
              (thread_with "gitInfo" (J.String "main"))) );
    (* ---- adversarial: turn / error / misalignment ---- *)
    ( "turn duplicate and required fields strict",
      is_error
        (M.turn_of_json
           (parse
              {|{"id":"u","id":"u2","items":[],"status":"completed"}|}))
      && is_error (M.turn_of_json (turn_with "items" (parse {|{}|})))
      && is_error
           (M.turn_of_json (turn_with "status" (J.String "done")))
      && is_error (M.turn_of_json (turn_with "status" J.Null))
      && is_error (M.turn_of_json (turn_with "id" (J.int 7)))
      && is_error
           (M.turn_of_json (drop_field "items" minimal_turn))
      && is_error (M.turn_of_json (parse {|"turn"|})) );
    ( "turn option and items view forged strict",
      is_error
        (M.turn_of_json (turn_with "clientTurnId" (J.int 7)))
      && is_error
           (M.turn_of_json (turn_with "startedAt" (J.String "10")))
      && is_error
           (M.turn_of_json (turn_with "durationMs" (parse {|1.5|})))
      && is_error
           (M.turn_of_json
              (turn_with "itemsView" (J.String "partial")))
      && is_error (M.turn_of_json (turn_with "itemsView" J.Null))
      && is_error (M.turn_of_json (turn_with "itemsView" (J.int 7)))
      && M.turn_items_view_of_string "notloaded" = None );
    ( "turn items forged strict",
      is_error
        (M.turn_of_json (turn_with "items" (J.Array [ J.int 7 ])))
      && is_error
           (M.turn_of_json
              (turn_with "items"
                 (J.Array [ parse {|{"type":"bogus","id":"x"}|} ])))
      && is_error
           (M.turn_of_json
              (turn_with "items"
                 (J.Array
                    [ parse {|{"type":"agentMessage","id":"a1"}|} ])))
      && is_error
           (M.turn_of_json
              (turn_with "items"
                 (J.Array
                    [
                      parse
                        {|{"type":"agentMessage","id":"a1","text":"hi","startedAtMs":"10"}|};
                    ])))
      && is_error
           (M.turn_of_json
              (turn_with "items"
                 (J.Array
                    [
                      parse
                        {|{"type":"agentMessage","type":"userMessage","id":"a1","text":"hi"}|};
                    ]))) );
    ( "turn error forged strict",
      is_error
        (M.turn_error_of_json (parse {|{"message":null}|}))
      && is_error (M.turn_error_of_json (parse {|{"message":7}|}))
      && is_error
           (M.turn_error_of_json
              (parse {|{"message":"m","codexErrorInfo":7}|}))
      && is_error
           (M.turn_error_of_json
              (parse {|{"message":"m","codexErrorInfo":true}|}))
      && is_error
           (M.turn_error_of_json
              (parse {|{"message":"m","additionalDetails":7}|}))
      && is_error
           (M.turn_error_of_json
              (parse {|{"message":"m","message":"m2"}|}))
      && is_error (M.turn_error_of_json (parse {|[]|})) );
    ( "misalignment forged strict and redacted",
      is_error
        (misalignment_result
           (parse {|{"steer":{"message":7}}|}))
      && is_error
           (misalignment_result (parse {|{"steer":{}}|}))
      && is_error
           (misalignment_result (parse {|{"errorType":7}|}))
      && is_error (misalignment_result (parse {|"policy"|}))
      && is_error
           (misalignment_result
              (parse
                 {|{"steer":{"message":"a"},"steer":{"message":"b"}}|}))
      && (match misalignment_result (parse {|null|}) with
          | Ok None -> true
          | _ -> false)
      && (match
            misalignment_result
              (parse {|{"steer":{"message":"secret steer"}}|})
          with
          | Ok (Some details) ->
              not
                (let debug = M.misalignment_debug details in
                 let rec contains i =
                   i + 6 <= String.length debug
                   && (String.sub debug i 6 = "secret"
                       || contains (i + 1))
                 in
                 contains 0)
          | _ -> false) );
    (* ---- adversarial: realtime history ---- *)
    ( "realtime params duplicate and required strict",
      is_error
        (realtime_params_result
           (parse {|{"threadId":"t1","threadId":"t2"}|}))
      && is_error (realtime_params_result (parse {|{}|}))
      && is_error
           (realtime_params_result (parse {|{"threadId":null}|}))
      && is_error
           (realtime_params_result (parse {|{"threadId":7}|}))
      && is_error (realtime_params_result (parse {|[]|})) );
    ( "realtime params numeric and order forged strict",
      is_error
        (realtime_params_result
           (set_field "afterPosition" (J.int (-1)) realtime_params))
      && is_error
           (realtime_params_result
              (set_field "snapshotEnd" (parse {|1.5|})
                 realtime_params))
      && is_error
           (realtime_params_result
              (set_field "limit" (J.int (-1)) realtime_params))
      && is_error
           (realtime_params_result
              (set_field "limit" (parse {|4294967296|})
                 realtime_params))
      && is_error
           (realtime_params_result
              (set_field "fromObservedAtMs" (J.String "100")
                 realtime_params))
      && is_error
           (realtime_params_result
              (set_field "order" (J.String "positionn")
                 realtime_params))
      && is_error
           (realtime_params_result
              (set_field "order" (J.int 7) realtime_params))
      && M.realtime_order_of_string "observed_at" = None );
    ( "realtime entry and response forged strict",
      is_error
        (realtime_entry_result
           (set_field "position" (J.int (-1)) realtime_entry))
      && is_error
           (realtime_entry_result (drop_field "item" realtime_entry))
      && is_error
           (realtime_entry_result
              (parse {|{"position":1,"position":2,"item":null}|}))
      && is_error
           (realtime_response_result
              (set_field "snapshotEnd" (J.int (-1))
                 realtime_response))
      && is_error
           (realtime_response_result
              (set_field "coverage" (J.String "done")
                 realtime_response))
      && is_error
           (realtime_response_result
              (set_field "data" (parse {|{}|}) realtime_response))
      && is_error
           (realtime_response_result
              (set_field "nextCursor" (J.int 7) realtime_response))
      && M.realtime_coverage_of_string "Ready" = None );
    ( "realtime item forged strict",
      is_error
        (realtime_entry_result
           (J.Object
              [
                ("position", J.int 1);
                ("item", drop_field "id" realtime_item);
              ]))
      && is_error
           (realtime_entry_result
              (J.Object
                 [
                   ("position", J.int 1);
                   ( "item",
                     set_field "observedAtMs" (J.String "150")
                        realtime_item );
                 ]))
      && is_error
           (realtime_entry_result
              (J.Object
                 [
                   ("position", J.int 1);
                   ( "item",
                     set_field "type" (J.String "bogus")
                        realtime_item );
                 ]))
      && is_error
           (realtime_entry_result
              (J.Object
                 [
                   ("position", J.int 1);
                   ( "item",
                     parse
                       {|{"id":"ri1","id":"ri2","realtimeSessionId":"rs1","type":"realtimeSessionStarted"}|}
                   );
                 ])) );
    (* ---- adversarial: serde helpers / direct enums ---- *)
    ( "empty path helper forged strict",
      is_error (empty_path_result (parse {|7|}))
      && is_error (empty_path_result (parse {|[]|}))
      && is_error (empty_path_result (parse {|true|}))
      && is_error (empty_path_result (parse {|{}|})) );
    ( "double option and direct enum forged strict",
      is_error
           (double_option_result [ ("k", J.int 7) ] "k")
      && M.thread_source_of_json (parse {|7|}) = None
      && M.thread_source_of_json (parse {|null|}) = None
      && M.thread_history_mode_of_json (parse {|7|}) = None );
    ( "gate intercepts forged thread provenance",
      is_error
        (thread_data_gate
           (thread_with "source" (parse {|{"custom":123}|})))
      && is_error
           (thread_data_gate
              (thread_with "status" (parse {|{"type":"bogus"}|})))
      && is_error
           (thread_data_gate
              (thread_with "ephemeral" (J.String "yes")))
      && is_ok (thread_data_gate full_thread) );
  ]

let check_count = List.length checks
