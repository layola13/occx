(* Protocol round 80: adversarial negative probes over the
   app-server v2 thread/turn wire codecs (protocol/v2
   thread.rs ThreadStart/ForkResponse + ThreadSettingsUpdate
   Params / turn.rs TurnEnvironmentParams + CyberAccess
   Program / model.rs ModelAccessPrograms + Daybreak
   Availability and core openai_models/access_programs.rs /
   realtime.rs ThreadRealtimeAppendText/StartParams +
   ThreadRealtimeItem / item.rs ToolRequestUserInputParams /
   feedback.rs FeedbackSaveParams/Response, plus
   ThreadSortKey and the thread/turn start wrappers).
   Primary occurrence census is complete; rounds 75-79
   closed the envelope, v2 payload, app-server wire,
   exec/policy/MCP wire and item/plugin wire, but these
   round-17 decoders were only exercised by positive
   surface semantics, so a forged wire was honoured:
   normalize_specs is type-blind, so required/optional
   String, bool, Vec<String>, i64/u64 and enum fields kept
   wrong types verbatim (model:7, isBlocking:"yes",
   clientManagedHandoffs:"yes", observedAtMs:"now"),
   approvalPolicy/approvalsReviewer/sandbox/
   activePermissionProfile/collaborationMode/transport/
   presentation shapes were never validated, a non-string
   daybreakAvailability read as Default although serde
   other only absorbs unknown strings, the core access
   decoder dropped non-string cyber elements and read
   duplicate cyber first-spelling-won, BTreeMap tags and
   channel prefixes kept duplicate keys verbatim, and
   legacy spellings were not normalized (isBlocking null
   stayed null instead of true, guardian_subagent and
   multiAgentMode "none" kept their alias spellings).
   Each probe is a wire that necessarily violates an
   upstream serde constraint (or a control pinning an
   upstream default / degradation) and asserts
   interception on the main decode path of each codec,
   plus the gate sub-path. Controls pin upstream
   semantics: no deny_unknown_fields on these structs
   (unknown and duplicate-unknown fields ignored,
   variant-foreign fields dropped), Option fields absent
   or null are None, double options distinguish omitted /
   null / value, serde defaults fill (multiAgentMode,
   isBlocking, role, daybreakAvailability), unknown
   daybreak strings read as Default and unknown core
   cyber programs are dropped, malformed instruction
   source paths are omitted by the projection, aliases
   normalize, reasoningEffort is a custom string, and
   BTreeMaps are duplicate-key last-wins sorted.
   Registered divergences, not probed as upstream-accept:
   thread/turn start inner fields beyond environments /
   multiAgentMode / cyberAccessProgram are carried
   verbatim by the delegated v2 specs, Thread/Turn rows
   inside lifecycle responses and turns pages are carried
   verbatim beyond their spec shapes, and the sandbox /
   approval values are validated but kept in their wire
   spelling rather than re-rendered.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module T = Codex_app_server_v2_thread_turn_codecs

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* thread/turn decoders *)
  | Gate_connected_round80

let wiring_registry =
  [
    ("thread_start_response_of_json", Reached_inside_protocol);
    ("thread_fork_response_of_json", Reached_inside_protocol);
    ("thread_settings_update_params_of_json",
     Reached_inside_protocol);
    ("thread_start_params_of_json", Reached_inside_protocol);
    ("turn_start_params_of_json", Reached_inside_protocol);
    ("turn_environment_params_of_json", Reached_inside_protocol);
    ("model_access_programs_of_json", Reached_inside_protocol);
    ("core_model_access_programs_of_json",
     Reached_inside_protocol);
    ("thread_realtime_append_text_params_of_json",
     Reached_inside_protocol);
    ("thread_realtime_start_params_of_json",
     Reached_inside_protocol);
    ("thread_realtime_item_of_json", Reached_inside_protocol);
    ("tool_request_user_input_params_of_json",
     Reached_inside_protocol);
    ("feedback_save_params_of_json", Reached_inside_protocol);
    ("feedback_save_response_of_json", Reached_inside_protocol);
    ("thread_sort_key_of_json", Reached_inside_protocol);
    ("cyber_access_program_of_json", Reached_inside_protocol);
    ("thread_turn_gate", Gate_connected_round80);
  ]

(* Gate sub-path: a thread lifecycle response off the wire
   is only honoured (approval/sandbox/profile provenance)
   when it parses strictly end to end. *)
let thread_turn_gate json = T.thread_start_response_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let thread_wire =
  {|{"id":"thread-id","sessionId":"thread-id","preview":"","ephemeral":false,"modelProvider":"openai","createdAt":1,"updatedAt":1,"status":{"type":"idle"},"cwd":"/tmp","cliVersion":"0.0.0","source":"exec","turns":[]}|}

(* [extra] is a comma-led field list; fields already in
   the base wire are replaced, not duplicated, so a probe
   mutates exactly one field. *)
let lifecycle extra =
  let base =
    match
      parse
        ({|{"thread":|} ^ thread_wire
       ^ {|,"model":"gpt-5","modelProvider":"openai","serviceTier":null,"cwd":"/tmp","approvalPolicy":"on-request","approvalsReviewer":"user","sandbox":{"type":"readOnly"},"reasoningEffort":null}|})
    with
    | J.Object fields -> fields
    | _ -> []
  in
  let overrides =
    if extra = "" then []
    else
      match parse ("{" ^ String.sub extra 1 (String.length extra - 1) ^ "}") with
      | J.Object fields -> fields
      | _ -> []
  in
  J.Object
    (List.map
       (fun (key, value) ->
         (key, Option.value (List.assoc_opt key overrides) ~default:value))
       base
    @ List.filter (fun (key, _) -> not (List.mem_assoc key base)) overrides)

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid lifecycle, settings, realtime and feedback wires",
      is_ok (T.thread_start_response_of_json (lifecycle ""))
      && is_ok (T.thread_fork_response_of_json (lifecycle ""))
      && is_ok
           (T.thread_settings_update_params_of_json
              (parse
                 {|{"threadId":"t-1","model":"gpt-5","effort":"high","summary":"auto","personality":"friendly","approvalPolicy":"never","sandboxPolicy":{"type":"dangerFullAccess"}}|}))
      && is_ok
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","transport":{"type":"webrtc","sdp":"offer"},"version":"v3","codexResponseHandoffMode":"bemTags"}|}))
      && is_ok
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","observedAtMs":42,"type":"frame","channels":{"voice_transcript":{"role":"user","text":"hi"}}}|}))
      && is_ok
           (T.feedback_save_params_of_json
              (parse
                 {|{"classification":"bug","savePath":"/tmp/f.zip","tags":{"a":"1"}}|}))
      && is_ok
           (T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","itemId":"c-1","questions":[],"isBlocking":false,"autoResolutionMs":60000}|})) );
    ( "unknown and duplicate-unknown fields ignored, foreign dropped",
      is_ok
        (T.thread_settings_update_params_of_json
           (parse
              {|{"threadId":"t-1","futureField":1,"futureField":2}|}))
      && is_ok
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"realtimeSessionStarted","text":"foreign"}|}))
      && is_ok
           (T.core_model_access_programs_of_json
              (parse
                 {|{"cyber":["standard"],"has_unknown_cyber_programs":true}|}))
      && is_ok
           (T.feedback_save_params_of_json
              (parse
                 {|{"classification":"bug","savePath":"/tmp/f.zip","futureField":1}|})) );
    ( "option absent or null none, double option three states",
      is_ok
        (T.thread_settings_update_params_of_json
           (parse {|{"threadId":"t-1","model":null,"cwd":null}|}))
      && (match
            T.thread_settings_update_params_of_json
              (parse {|{"threadId":"t-1","serviceTier":null}|})
          with
          | Ok normalized ->
              J.find "serviceTier" normalized = Some J.Null
          | Error _ -> false)
      && (match
            T.thread_settings_update_params_of_json
              (parse {|{"threadId":"t-1"}|})
          with
          | Ok normalized -> J.find "serviceTier" normalized = None
          | Error _ -> false)
      && (match
            T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"text","prompt":null}|})
          with
          | Ok normalized -> J.find "prompt" normalized = Some J.Null
          | Error _ -> false) );
    ( "serde defaults fill multiagent, blocking, role, daybreak",
      (match T.thread_start_response_of_json (lifecycle "") with
       | Ok normalized ->
           J.find "multiAgentMode" normalized
           = Some (J.String "explicitRequestOnly")
           && J.find "disabledPluginIds" normalized
              = Some (J.Array [])
           && J.find "activePermissionProfile" normalized = Some J.Null
       | Error _ -> false)
      && (match
            T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","itemId":"c-1","questions":[]}|})
          with
          | Ok normalized ->
              J.find "isBlocking" normalized = Some (J.Bool true)
          | Error _ -> false)
      && (match
            T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","itemId":"c-1","questions":[],"isBlocking":null}|})
          with
          | Ok normalized ->
              J.find "isBlocking" normalized = Some (J.Bool true)
          | Error _ -> false)
      && (match
            T.thread_realtime_append_text_params_of_json
              (parse {|{"threadId":"t-1","text":"hello"}|})
          with
          | Ok normalized ->
              J.find "role" normalized = Some (J.String "user")
          | Error _ -> false)
      && (match
            T.model_access_programs_of_json
              (parse {|{"cyber":["standard"]}|})
          with
          | Ok normalized ->
              J.find "daybreakAvailability" normalized
              = Some (J.String "default")
          | Error _ -> false) );
    ( "degradations: unknown daybreak and cyber, aliases normalize",
      (match
         T.model_access_programs_of_json
           (parse
              {|{"cyber":["standard"],"daybreakAvailability":"futureStatus"}|})
       with
       | Ok normalized ->
           J.find "daybreakAvailability" normalized
           = Some (J.String "default")
       | Error _ -> false)
      && (match
            T.core_model_access_programs_of_json
              (parse
                 {|{"cyber":["standard","future_program"],"daybreak_availability":"future_status"}|})
          with
          | Ok normalized ->
              J.find "cyber" normalized
              = Some (J.Array [ J.String "standard" ])
              && J.find "daybreak_availability" normalized
                 = Some (J.String "default")
          | Error _ -> false)
      && (match
            T.thread_start_response_of_json
              (parse
                 ({|{"thread":|} ^ thread_wire
                ^ {|,"model":"gpt-5","modelProvider":"openai","serviceTier":null,"cwd":"/tmp","approvalPolicy":"on-request","approvalsReviewer":"guardian_subagent","sandbox":{"type":"readOnly"},"reasoningEffort":"custom-effort","multiAgentMode":"none","instructionSources":["relative/path.md"]}|}))
          with
          | Ok normalized ->
              J.find "approvalsReviewer" normalized
              = Some (J.String "auto_review")
              && J.find "multiAgentMode" normalized
                 = Some
                     (J.Object [ ("custom", J.String "") ])
              && T.response_instruction_source_path_uris normalized
                 = []
          | Error _ -> false) );
    ( "btreemap tags and channel prefixes last wins sorted",
      (match
         T.feedback_save_params_of_json
           (parse
              {|{"classification":"bug","savePath":"/tmp/f.zip","tags":{"b":"1","a":"2","b":"3"}}|})
       with
       | Ok normalized ->
           J.find "tags" normalized
           = Some
               (J.Object
                  [ ("a", J.String "2"); ("b", J.String "3") ])
       | Error _ -> false)
      && (match
            T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","codexResponseHandoffChannelPrefixes":{"final":["[DONE]"],"analysis":["[A]"],"final":["[END]"]}}|})
          with
          | Ok normalized ->
              J.find "codexResponseHandoffChannelPrefixes" normalized
              = Some
                  (J.Object
                     [
                       ("analysis", J.Array [ J.String "[A]" ]);
                       ("final", J.Array [ J.String "[END]" ]);
                     ])
          | Error _ -> false) );
    ( "sort key, cyber formats and collaboration alias normalize",
      T.thread_sort_key_of_json (parse {|"created_at"|})
      = Ok (J.String "created_at")
      && T.cyber_access_program_to_core "daybreakBlue"
         = Ok (J.String "daybreak_blue")
      && (match
            T.thread_settings_update_params_of_json
              (parse
                 {|{"threadId":"t-1","collaborationMode":{"mode":"code","settings":{"model":"gpt-5"}}}|})
          with
          | Ok normalized -> (
              match J.find "collaborationMode" normalized with
              | Some collaboration ->
                  J.find "mode" collaboration
                  = Some (J.String "default")
                  && (match J.find "settings" collaboration with
                      | Some settings ->
                          J.find "reasoning_effort" settings
                          = Some J.Null
                          && J.find "developer_instructions" settings
                             = Some J.Null
                      | None -> false)
              | None -> false)
          | Error _ -> false) );
    (* ---- adversarial: forged lifecycle provenance ---- *)
    ( "lifecycle scalar shapes rejected",
      is_error
        (T.thread_start_response_of_json
           (parse
              ({|{"thread":|} ^ thread_wire
             ^ {|,"model":7,"modelProvider":"openai","serviceTier":null,"cwd":"/tmp","approvalPolicy":"on-request","approvalsReviewer":"user","sandbox":{"type":"readOnly"},"reasoningEffort":null}|})))
      && is_error
           (T.thread_start_response_of_json (lifecycle {|,"cwd":7|}))
      && is_error
           (T.thread_fork_response_of_json
              (lifecycle {|,"serviceTier":7|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"reasoningEffort":7|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"isolatedDynamicTools":"yes"|})) );
    ( "lifecycle vec shapes rejected",
      is_error
        (T.thread_start_response_of_json
           (lifecycle {|,"disabledPluginIds":[7]|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"runtimeWorkspaceRoots":"/tmp"|}))
      && is_error
           (T.thread_fork_response_of_json
              (lifecycle {|,"instructionSources":[7]|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"disabledPluginIds":null|})) );
    ( "lifecycle forged approval and reviewer rejected",
      is_error
        (T.thread_start_response_of_json
           (lifecycle {|,"approvalPolicy":"forged"|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle
                 {|,"approvalPolicy":{"granular":{"sandbox_approval":true,"rules":true}}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle
                 {|,"approvalPolicy":{"granular":{"sandbox_approval":"yes","rules":true,"mcp_elicitations":true}}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"approvalsReviewer":"forged"|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"approvalPolicy":"on-failure"|})) );
    ( "lifecycle forged sandbox, profile and multiagent rejected",
      is_error
        (T.thread_start_response_of_json
           (lifecycle {|,"sandbox":{"type":"forged"}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle
                 {|,"sandbox":{"type":"readOnly","networkAccess":"yes"}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle
                 {|,"sandbox":{"type":"readOnly","access":{"type":"restricted"}}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"activePermissionProfile":{"id":7}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"multiAgentMode":"forged"|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"multiAgentMode":{"custom":7}|})) );
    (* ---- adversarial: forged settings / environments ---- *)
    ( "settings update scalar and vec shapes rejected",
      is_error
        (T.thread_settings_update_params_of_json
           (parse {|{"threadId":7}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse {|{"threadId":"t-1","disabledPluginIds":[7]}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse {|{"threadId":"t-1","cwd":7,"model":7}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse
                 {|{"threadId":"t-1","serviceTier":7,"permissions":7}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse {|{"threadId":"t-1","effort":7}|})) );
    ( "settings forged enums and collaboration rejected",
      is_error
        (T.thread_settings_update_params_of_json
           (parse {|{"threadId":"t-1","summary":"forged"}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse {|{"threadId":"t-1","personality":"forged"}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse
                 {|{"threadId":"t-1","collaborationMode":{"mode":"forged","settings":{"model":"gpt-5"}}}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse
                 {|{"threadId":"t-1","collaborationMode":{"mode":"plan","settings":{"model":7}}}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse
                 {|{"threadId":"t-1","sandboxPolicy":{"type":"forged"},"approvalPolicy":"forged"}|})) );
    ( "turn environment element shapes rejected",
      is_error
        (T.turn_environment_params_of_json
           (parse {|{"environmentId":7,"cwd":"/tmp"}|}))
      && is_error
           (T.turn_environment_params_of_json
              (parse {|{"environmentId":"e-1","cwd":7}|}))
      && is_error
           (T.turn_start_params_of_json
              (parse
                 {|{"threadId":"t-1","input":[],"environments":[{"environmentId":"e-1","cwd":"/tmp","runtimeWorkspaceRoots":[7]}]}|}))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse
                 {|{"threadId":"t-1","environments":[{"environmentId":"e-1"}]}|})) );
    (* ---- adversarial: forged access programs ---- *)
    ( "access program shapes and duplicate cyber rejected",
      is_error
        (T.model_access_programs_of_json
           (parse
              {|{"cyber":["standard"],"daybreakAvailability":7}|}))
      && is_error
           (T.core_model_access_programs_of_json
              (parse {|{"cyber":[7]}|}))
      && is_error
           (T.core_model_access_programs_of_json
              (parse
                 {|{"cyber":["standard"],"cyber":["daybreak_blue"]}|}))
      && is_error
           (T.core_model_access_programs_of_json
              (parse
                 {|{"cyber":["standard"],"daybreak_availability":7}|}))
      && is_error
           (T.model_access_programs_of_json
              (parse {|{"cyber":["forged"]}|})) );
    (* ---- adversarial: forged realtime wires ---- *)
    ( "realtime append and start scalar bool shapes rejected",
      is_error
        (T.thread_realtime_append_text_params_of_json
           (parse {|{"threadId":7,"text":"hello"}|}))
      && is_error
           (T.thread_realtime_append_text_params_of_json
              (parse {|{"threadId":"t-1","text":7}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","clientManagedHandoffs":"yes"}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","includeStartupContext":"yes","model":7}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","prompt":7}|})) );
    ( "realtime start enums, transport and prefixes rejected",
      is_error
        (T.thread_realtime_start_params_of_json
           (parse
              {|{"threadId":"t-1","outputModality":"audio","codexResponseHandoffMode":"forged"}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","version":"v9"}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","transport":{"type":"forged"}}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","transport":{"type":"webrtc","sdp":7}}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","transport":{"type":"existingCall"}}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","codexResponseHandoffChannelPrefixes":{"analysis":[7]}}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","initialItems":[{"role":"user","text":7}]}|})) );
    ( "realtime item scalar and timestamp shapes rejected",
      is_error
        (T.thread_realtime_item_of_json
           (parse
              {|{"id":7,"realtimeSessionId":"s-1","type":"realtimeSessionStarted"}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","observedAtMs":"now","type":"realtimeSessionStarted"}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","observedAtMs":1.5,"type":"realtimeSessionStarted"}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"transcriptSegment","role":"user","text":7}|})) );
    ( "realtime item variant enums and frame shapes rejected",
      is_error
        (T.thread_realtime_item_of_json
           (parse
              {|{"id":"i-1","realtimeSessionId":"s-1","type":"realtimeSessionClosed","outcome":"forged"}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"turnInputAccepted","handoffId":"h-1","turnId":"u-1","mode":"forged","sourceEventIds":[],"inputItemId":"i-2","input":"hi"}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"sessionInputSaved","reason":"forged","sourceEventIds":[7],"inputItemId":"i-2","input":"hi"}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"frame","channels":{"voice_transcript":{"role":"forged","text":"hi"}}}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"bemItemPromoted","turnId":"u-1","itemId":"i-2","presentation":{"type":"inlineVisualization","index":4294967296}}|})) );
    (* ---- adversarial: forged tool / feedback wires ---- *)
    ( "tool request user input shapes rejected",
      is_error
        (T.tool_request_user_input_params_of_json
           (parse
              {|{"threadId":7,"turnId":"u-1","itemId":"c-1","questions":[]}|}))
      && is_error
           (T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","itemId":"c-1","questions":[],"isBlocking":"yes"}|}))
      && is_error
           (T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","itemId":"c-1","questions":[],"autoResolutionMs":-1}|}))
      && is_error
           (T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","itemId":"c-1","questions":[{"id":"q1","header":7,"question":"Continue?","options":[{"label":7,"description":"Yes."}]}]}|})) );
    ( "feedback save and response shapes rejected",
      is_error
        (T.feedback_save_params_of_json
           (parse {|{"classification":7,"savePath":"/tmp/f.zip"}|}))
      && is_error
           (T.feedback_save_params_of_json
              (parse
                 {|{"classification":"bug","reason":7,"savePath":"/tmp/f.zip"}|}))
      && is_error
           (T.feedback_save_params_of_json
              (parse
                 {|{"classification":"bug","extraLogFiles":[7],"savePath":"/tmp/f.zip"}|}))
      && is_error
           (T.feedback_save_params_of_json
              (parse
                 {|{"classification":"bug","tags":{"a":7},"savePath":"/tmp/f.zip"}|}))
      && is_error
           (T.feedback_save_response_of_json
              (parse
                 {|{"savedPath":"/tmp/f.zip","threadId":7,"promptHash":7}|})) );
    ( "duplicate inner known fields rejected",
      is_error
        (T.thread_settings_update_params_of_json
           (parse
              {|{"threadId":"t-1","collaborationMode":{"mode":"plan","mode":"default","settings":{"model":"gpt-5"}}}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"audio","transport":{"type":"webrtc","type":"websocket","sdp":"offer"}}|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"frame","channels":{"voice_transcript":{"role":"user","text":"hi"},"voice_transcript":{"role":"user","text":"forged"}}}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle
                 {|,"activePermissionProfile":{"id":":workspace","id":"forged"}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle
                 {|,"approvalPolicy":{"granular":{"sandbox_approval":true,"rules":true,"rules":false,"mcp_elicitations":true}}|})) );
    (* ---- adversarial: already-strict paths, pinned ---- *)
    ( "required fields missing or forged to null rejected",
      is_error
        (T.thread_settings_update_params_of_json (parse {|{}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse {|{"threadId":"t-1"}|}))
      && is_error
           (T.feedback_save_params_of_json
              (parse {|{"classification":"bug","savePath":null}|}))
      && is_error
           (T.thread_start_response_of_json
              (lifecycle {|,"model":null|})) );
    ( "non-object wires rejected by thread turn structs",
      is_error (T.thread_start_response_of_json (parse {|[]|}))
      && is_error
           (T.thread_settings_update_params_of_json (parse {|"x"|}))
      && is_error (T.thread_realtime_item_of_json (parse {|[]|}))
      && is_error (T.feedback_save_params_of_json J.Null)
      && is_error (T.core_model_access_programs_of_json (parse {|[]|})) );
    ( "forged enum spellings on validated paths rejected",
      is_error
        (T.thread_realtime_append_text_params_of_json
           (parse
              {|{"threadId":"t-1","text":"hello","role":"forged"}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","outputModality":"forged"}|}))
      && is_error
           (T.turn_start_params_of_json
              (parse
                 {|{"threadId":"t-1","input":[],"cyberAccessProgram":"forged"}|}))
      && is_error (T.thread_sort_key_of_json (parse {|"forged_at"|}))
      && is_error
           (T.thread_realtime_item_of_json
              (parse
                 {|{"id":"i-1","realtimeSessionId":"s-1","type":"forged"}|})) );
    ( "duplicate known fields rejected on spec decoders",
      is_error
        (T.thread_start_response_of_json
           (parse
              ({|{"thread":|} ^ thread_wire
             ^ {|,"model":"gpt-5","model":"forged","modelProvider":"openai","serviceTier":null,"cwd":"/tmp","approvalPolicy":"on-request","approvalsReviewer":"user","sandbox":{"type":"readOnly"},"reasoningEffort":null}|})))
      && is_error
           (T.thread_settings_update_params_of_json
              (parse {|{"threadId":"t-1","threadId":"forged"}|}))
      && is_error
           (T.thread_realtime_start_params_of_json
              (parse
                 {|{"threadId":"t-1","threadId":"forged","outputModality":"audio"}|}))
      && is_error
           (T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","itemId":"c-1","questions":[],"isBlocking":true,"isBlocking":false}|})) );
  ]

let check_count = List.length checks
