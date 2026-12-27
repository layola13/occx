(* Protocol unit-test surface round 21 (2026-12-27, protocol
   line): server-notification params wire strictness cluster,
   the residual registered in round 20 -- the eight
   server_notification_definitions! arms the envelope defines
   (thread/status/changed, thread/goal/updated,
   thread/goal/cleared, thread/settings/updated,
   turn/moderationMetadata, model/safetyBuffering/updated,
   thread/realtime/started,
   thread/realtime/outputAudio/delta).  The depth tail is 0
   named cases, so this continues the neighbouring fail-open
   surface: Object_specs checks presence/defaults/duplicates
   but not the type of a present field, so a forged
   ThreadStatus tag, a near-miss goal status, a numeric
   approvalPolicy / sandboxPolicy / model inside
   ThreadSettings, a string showBufferingUi, a near-miss
   realtime version and an out-of-range audio sampleRate all
   decoded as typed wire.  No upstream cases are transcribed
   (these envelope arms have no upstream unit cases of their
   own beyond the already-pinned common.rs surface), so the
   399 denominator is unchanged; every pin is the upstream
   production serde semantics (v2/thread.rs ThreadStatus
   tag="type" camelCase + ThreadActiveFlag / ThreadGoal /
   ThreadSettings, v2/model.rs safety buffering,
   v2/realtime.rs started + audio chunk u32/u16,
   RealtimeConversationVersion snake_case v1/v2/v3),
   semantic 1:1, no assertion weakened to pass.  Unknown
   fields stay ignored; Option fields absent-or-null read
   None; duplicate known fields error (never first-wins);
   serde defaults fill on decode (disabledPluginIds,
   environments, multiAgentMode).
   Lion four-way: pure semantics 28 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Deviations are fixed in production bodies, never here. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let notify method_ params =
  C.server_notification_of_json
    (J.Object [ ("method", J.String method_); ("params", parse params) ])

let params_of method_ params =
  match notify method_ params with
  | Ok notification -> C.server_notification_to_params notification
  | Error _ -> J.Null

(* ---------- thread/status/changed ---------- *)

let status = "thread/status/changed"

let checks_status =
  [
    ( "status_unit_variants_roundtrip",
      is_ok (notify status {|{"threadId":"t1","status":{"type":"idle"}}|})
      && is_ok
           (notify status {|{"threadId":"t1","status":{"type":"notLoaded"}}|})
      && is_ok
           (notify status
              {|{"threadId":"t1","status":{"type":"systemError"}}|})
      && J.find "status"
           (params_of status {|{"threadId":"t1","status":{"type":"idle"}}|})
         = Some (parse {|{"type":"idle"}|}) );
    ( "status_active_flags_roundtrip",
      is_ok
        (notify status
           {|{"threadId":"t1","status":{"type":"active","activeFlags":["waitingOnApproval","waitingOnUserInput"]}}|})
      && is_ok
           (notify status
              {|{"threadId":"t1","status":{"type":"active","activeFlags":[]}}|}) );
    ( "status_forged_tag_never_decodes",
      (* a near-miss status must never read as a live thread *)
      is_error (notify status {|{"threadId":"t1","status":{"type":"Idle"}}|})
      && is_error
           (notify status {|{"threadId":"t1","status":{"type":"running"}}|})
      && is_error (notify status {|{"threadId":"t1","status":"idle"}|})
      && is_error (notify status {|{"threadId":"t1","status":{}}|})
      && is_error (notify status {|{"threadId":"t1","status":null}|})
      && is_error (notify status {|{"threadId":1,"status":{"type":"idle"}}|})
      && is_error (notify status {|{"status":{"type":"idle"}}|}) );
    ( "status_active_flags_closed_and_required",
      is_error
        (notify status
           {|{"threadId":"t1","status":{"type":"active","activeFlags":["waiting_on_approval"]}}|})
      && is_error
           (notify status
              {|{"threadId":"t1","status":{"type":"active","activeFlags":[1]}}|})
      && is_error
           (notify status
              {|{"threadId":"t1","status":{"type":"active","activeFlags":"waitingOnApproval"}}|})
      && is_error (notify status {|{"threadId":"t1","status":{"type":"active"}}|})
      && is_error
           (notify status
              {|{"threadId":"t1","threadId":"t2","status":{"type":"idle"}}|})
      && J.find "future"
           (params_of status
              {|{"threadId":"t1","status":{"type":"idle"},"future":1}|})
         = None );
  ]

(* ---------- thread/goal/updated + cleared ---------- *)

let goal_updated = "thread/goal/updated"

let goal_json =
  {|{"threadId":"t1","objective":"ship","status":"active","tokenBudget":10000,"tokensUsed":123,"timeUsedSeconds":45,"createdAt":1700000000,"updatedAt":1700000123}|}

let checks_goal =
  [
    ( "goal_updated_roundtrip_and_turn_null",
      is_ok
        (notify goal_updated
           ({|{"threadId":"t1","turnId":"turn-1","goal":|} ^ goal_json ^ "}"))
      && J.find "turnId"
           (params_of goal_updated
              ({|{"threadId":"t1","goal":|} ^ goal_json ^ "}"))
         = Some J.Null );
    ( "goal_status_closed_camel_case",
      List.for_all
        (fun value ->
          is_ok
            (notify goal_updated
               ({|{"threadId":"t1","goal":{"threadId":"t1","objective":"o","status":"|}
                ^ value
                ^ {|","tokenBudget":null,"tokensUsed":0,"timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|})))
        [ "active"; "paused"; "blocked"; "usageLimited"; "budgetLimited";
          "complete" ]
      && is_error
           (notify goal_updated
              {|{"threadId":"t1","goal":{"threadId":"t1","objective":"o","status":"usage_limited","tokenBudget":null,"tokensUsed":0,"timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|})
      && is_error
           (notify goal_updated
              {|{"threadId":"t1","goal":{"threadId":"t1","objective":"o","status":"done","tokenBudget":null,"tokensUsed":0,"timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|}) );
    ( "goal_numeric_fields_i64_typed",
      is_error
        (notify goal_updated
           {|{"threadId":"t1","goal":{"threadId":"t1","objective":"o","status":"active","tokenBudget":"100","tokensUsed":0,"timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|})
      && is_error
           (notify goal_updated
              {|{"threadId":"t1","goal":{"threadId":"t1","objective":"o","status":"active","tokenBudget":1.5,"tokensUsed":0,"timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|})
      && is_error
           (notify goal_updated
              {|{"threadId":"t1","goal":{"threadId":"t1","objective":"o","status":"active","tokenBudget":null,"tokensUsed":"0","timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|})
      && is_error
           (notify goal_updated
              {|{"threadId":"t1","goal":{"threadId":"t1","objective":1,"status":"active","tokenBudget":null,"tokensUsed":0,"timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|})
      && is_error
           (notify goal_updated
              ({|{"threadId":1,"goal":|} ^ goal_json ^ "}"))
      && is_error
           (notify goal_updated
              ({|{"threadId":"t1","turnId":1,"goal":|} ^ goal_json ^ "}")) );
    ( "goal_missing_and_duplicate_fields_rejected",
      is_error (notify goal_updated {|{"threadId":"t1"}|})
      && is_error
           (notify goal_updated
              {|{"threadId":"t1","goal":{"threadId":"t1","status":"active","tokenBudget":null,"tokensUsed":0,"timeUsedSeconds":0,"createdAt":0,"updatedAt":0}}|})
      && is_error
           (notify goal_updated
              ({|{"threadId":"t1","threadId":"t2","goal":|} ^ goal_json ^ "}")) );
    ( "goal_cleared_roundtrip",
      is_ok (notify "thread/goal/cleared" {|{"threadId":"t1"}|})
      && J.find "future"
           (params_of "thread/goal/cleared" {|{"threadId":"t1","future":1}|})
         = None );
    ( "goal_cleared_thread_id_typed",
      is_error (notify "thread/goal/cleared" {|{"threadId":1}|})
      && is_error (notify "thread/goal/cleared" {|{}|})
      && is_error
           (notify "thread/goal/cleared"
              {|{"threadId":"t1","threadId":"t2"}|}) );
  ]

(* ---------- thread/settings/updated ---------- *)

let settings_method = "thread/settings/updated"

let settings_json =
  {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"gpt-5.4","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"gpt-5.4","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}

let settings_params inner =
  {|{"threadId":"t1","threadSettings":|} ^ inner ^ "}"

let checks_settings =
  [
    ( "settings_full_roundtrip_and_defaults_fill",
      is_ok (notify settings_method (settings_params settings_json))
      && (let params =
            params_of settings_method (settings_params settings_json)
          in
          match J.find "threadSettings" params with
          | Some settings ->
              J.find "disabledPluginIds" settings = Some (J.Array [])
              && J.find "environments" settings = Some J.Null
              && J.find "multiAgentMode" settings
                 = Some (J.String "explicitRequestOnly")
          | None -> false) );
    ( "settings_approval_policy_forged_never_decodes",
      (* a forged approval policy inside a settings update
         must never widen approvals *)
      is_error
        (notify settings_method
           (settings_params
              {|{"cwd":"/tmp/repo","approvalPolicy":"on-failure","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":1,"approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_ok
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":{"granular":{"sandbox_approval":true,"rules":false,"mcp_elicitations":true}},"approvalsReviewer":"auto_review","sandboxPolicy":{"type":"readOnly"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":"high","summary":"auto","collaborationMode":{"mode":"plan","settings":{"model":"m","reasoning_effort":"low","developer_instructions":"x"}},"personality":"friendly"}|})) );
    ( "settings_sandbox_and_reviewer_closed",
      is_error
        (notify settings_method
           (settings_params
              {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"danger-full-access"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"autoReview","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && (let params =
            params_of settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"guardian_subagent","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|})
          in
          match J.find "threadSettings" params with
          | Some settings ->
              J.find "approvalsReviewer" settings
              = Some (J.String "auto_review")
          | None -> false) );
    ( "settings_identity_fields_typed",
      is_error
        (notify settings_method
           (settings_params
              {|{"cwd":1,"approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":1,"modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error (notify settings_method {|{"threadId":1,"threadSettings":{}}|})
      && is_error (notify settings_method {|{"threadId":"t1"}|})
      && is_error
           (notify settings_method
              {|{"threadId":"t1","threadSettings":{"cwd":"/tmp/repo","model":"m"}}|}) );
    ( "settings_collaboration_mode_typed",
      is_error
        (notify settings_method
           (settings_params
              {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"Plan","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":1,"reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_ok
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"code","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|})) );
    ( "settings_optional_surfaces_typed",
      is_error
        (notify settings_method
           (settings_params
              {|{"disabledPluginIds":[1],"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error
           (notify settings_method
              (settings_params
                 {|{"environments":[{"environmentId":1,"cwd":"/tmp","runtimeWorkspaceRoots":[]}],"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":{"id":1},"model":"m","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":null}|}))
      && is_error
           (notify settings_method
              (settings_params
                 {|{"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"m","modelProvider":"openai","serviceTier":1,"effort":1,"summary":"Auto","collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":"Friendly","multiAgentMode":"ExplicitRequestOnly"}|}))
      && is_ok
           (notify settings_method
              (settings_params
                 {|{"disabledPluginIds":["p1"],"environments":[],"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":{"id":":workspace"},"model":"m","modelProvider":"openai","serviceTier":"fast","effort":"custom-effort","summary":"detailed","collaborationMode":{"mode":"default","settings":{"model":"m","reasoning_effort":null,"developer_instructions":null}},"personality":"pragmatic","multiAgentMode":"proactive"}|})) );
  ]

(* ---------- turn/moderationMetadata ---------- *)

let checks_moderation =
  [
    ( "moderation_metadata_any_value_roundtrip",
      is_ok
        (notify "turn/moderationMetadata"
           {|{"threadId":"t1","turnId":"turn-1","metadata":{"presentation":"inline"}}|})
      && is_ok
           (notify "turn/moderationMetadata"
              {|{"threadId":"t1","turnId":"turn-1","metadata":null}|})
      && is_ok
           (notify "turn/moderationMetadata"
              {|{"threadId":"t1","turnId":"turn-1","metadata":[1,"x"]}|}) );
    ( "moderation_identity_and_presence_typed",
      is_error
        (notify "turn/moderationMetadata"
           {|{"threadId":1,"turnId":"turn-1","metadata":{}}|})
      && is_error
           (notify "turn/moderationMetadata"
              {|{"threadId":"t1","turnId":1,"metadata":{}}|})
      && is_error
           (notify "turn/moderationMetadata"
              {|{"threadId":"t1","turnId":"turn-1"}|}) );
  ]

(* ---------- model/safetyBuffering/updated ---------- *)

let safety = "model/safetyBuffering/updated"

let checks_safety =
  [
    ( "safety_buffering_roundtrip",
      is_ok
        (notify safety
           {|{"threadId":"t1","turnId":"turn-1","model":"current-model","useCases":["cyber"],"reasons":["user_risk"],"showBufferingUi":true,"fasterModel":"faster-model"}|})
      && J.find "fasterModel"
           (params_of safety
              {|{"threadId":"t1","turnId":"turn-1","model":"m","useCases":[],"reasons":[],"showBufferingUi":false}|})
         = Some J.Null );
    ( "safety_buffering_lists_and_flag_typed",
      (* a string flag must never read as show-the-buffering-UI *)
      is_error
        (notify safety
           {|{"threadId":"t1","turnId":"turn-1","model":"m","useCases":"cyber","reasons":[],"showBufferingUi":true,"fasterModel":null}|})
      && is_error
           (notify safety
              {|{"threadId":"t1","turnId":"turn-1","model":"m","useCases":[1],"reasons":[],"showBufferingUi":true,"fasterModel":null}|})
      && is_error
           (notify safety
              {|{"threadId":"t1","turnId":"turn-1","model":"m","useCases":[],"reasons":[null],"showBufferingUi":true,"fasterModel":null}|})
      && is_error
           (notify safety
              {|{"threadId":"t1","turnId":"turn-1","model":"m","useCases":[],"reasons":[],"showBufferingUi":"yes","fasterModel":null}|}) );
    ( "safety_buffering_identity_typed",
      is_error
        (notify safety
           {|{"threadId":1,"turnId":"turn-1","model":"m","useCases":[],"reasons":[],"showBufferingUi":true,"fasterModel":null}|})
      && is_error
           (notify safety
              {|{"threadId":"t1","turnId":"turn-1","model":1,"useCases":[],"reasons":[],"showBufferingUi":true,"fasterModel":null}|})
      && is_error
           (notify safety
              {|{"threadId":"t1","turnId":"turn-1","model":"m","useCases":[],"reasons":[],"showBufferingUi":true,"fasterModel":1}|}) );
  ]

(* ---------- thread/realtime/started ---------- *)

let realtime_started = "thread/realtime/started"

let checks_realtime_started =
  [
    ( "realtime_started_versions_roundtrip",
      List.for_all
        (fun version ->
          is_ok
            (notify realtime_started
               ({|{"threadId":"t1","realtimeSessionId":"sess-1","version":"|}
                ^ version ^ {|"}|})))
        [ "v1"; "v2"; "v3" ]
      && J.find "realtimeSessionId"
           (params_of realtime_started
              {|{"threadId":"t1","version":"v2"}|})
         = Some J.Null );
    ( "realtime_started_version_closed_snake_case",
      is_error
        (notify realtime_started
           {|{"threadId":"t1","realtimeSessionId":null,"version":"V1"}|})
      && is_error
           (notify realtime_started
              {|{"threadId":"t1","realtimeSessionId":null,"version":"v4"}|})
      && is_error
           (notify realtime_started
              {|{"threadId":"t1","realtimeSessionId":null,"version":1}|})
      && is_error (notify realtime_started {|{"threadId":"t1"}|}) );
    ( "realtime_started_identity_typed",
      is_error
        (notify realtime_started
           {|{"threadId":1,"realtimeSessionId":null,"version":"v1"}|})
      && is_error
           (notify realtime_started
              {|{"threadId":"t1","realtimeSessionId":1,"version":"v1"}|})
      && is_error
           (notify realtime_started
              {|{"threadId":"t1","threadId":"t2","version":"v1"}|}) );
  ]

(* ---------- thread/realtime/outputAudio/delta ---------- *)

let audio_delta = "thread/realtime/outputAudio/delta"

let checks_audio =
  [
    ( "audio_delta_roundtrip",
      is_ok
        (notify audio_delta
           {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":512,"itemId":null}}|})
      && (let params =
            params_of audio_delta
              {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":24000,"numChannels":1}}|}
          in
          match J.find "audio" params with
          | Some audio ->
              J.find "samplesPerChannel" audio = Some J.Null
              && J.find "itemId" audio = Some J.Null
          | None -> false) );
    ( "audio_chunk_numeric_ranges_typed",
      is_error
        (notify audio_delta
           {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":-1,"numChannels":1,"samplesPerChannel":null,"itemId":null}}|})
      && is_error
           (notify audio_delta
              {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":4294967296,"numChannels":1,"samplesPerChannel":null,"itemId":null}}|})
      && is_error
           (notify audio_delta
              {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":24000.5,"numChannels":1,"samplesPerChannel":null,"itemId":null}}|})
      && is_error
           (notify audio_delta
              {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":24000,"numChannels":65536,"samplesPerChannel":null,"itemId":null}}|})
      && is_error
           (notify audio_delta
              {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":-1,"itemId":null}}|}) );
    ( "audio_chunk_identity_typed",
      is_error
        (notify audio_delta
           {|{"threadId":1,"audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":null,"itemId":null}}|})
      && is_error
           (notify audio_delta
              {|{"threadId":"t1","audio":{"data":1,"sampleRate":24000,"numChannels":1,"samplesPerChannel":null,"itemId":null}}|})
      && is_error
           (notify audio_delta
              {|{"threadId":"t1","audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":null,"itemId":1}}|})
      && is_error (notify audio_delta {|{"threadId":"t1"}|})
      && is_error
           (notify audio_delta
              {|{"threadId":"t1","audio":{"data":"AQID","data":"AQID","sampleRate":24000,"numChannels":1}}|}) );
  ]

(* ---------- envelope level ---------- *)

let checks_envelope =
  [
    ( "notification_make_path_and_reasons_agree",
      (* make_server_notification (typed construction) and the
         wire decode path must reject the same forged params,
         and experimental reasons survive the strict decode *)
      is_error
        (C.make_server_notification "ThreadStatusChanged"
           (parse {|{"threadId":"t1","status":{"type":"running"}}|}))
      && is_error
           (C.make_server_notification "ThreadRealtimeStarted"
              (parse {|{"threadId":"t1","version":"v4"}|}))
      && (match notify settings_method (settings_params settings_json) with
          | Ok notification ->
              C.server_notification_experimental_reason notification
              = Some "thread/settings/updated"
          | Error _ -> false)
      && (match notify status {|{"threadId":"t1","status":{"type":"idle"}}|} with
          | Ok notification ->
              C.server_notification_experimental_reason notification = None
              && C.server_notification_method notification = status
          | Error _ -> false) );
  ]

let checks =
  checks_status @ checks_goal @ checks_settings @ checks_moderation
  @ checks_safety @ checks_realtime_started @ checks_audio @ checks_envelope

(* Zero upstream cases for these envelope arms: nothing
   transcribed into the 399 denominator, which stays
   unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict server-notification
   envelope decoder so the cluster is reachable on the sub
   path, not only from the selfcheck. *)
let server_notification_wire_strict_depth_gate wire =
  C.server_notification_of_json wire

let wiring_registry =
  [
    ("server_notification_of_json", "main");
    ("make_server_notification", "main");
    ("server_notification_wire_strict_depth_gate", "sub");
  ]
