(* App-server server-notification params strict codecs
   (unit-test round 21, 2026-12-27), semantic 1:1 for the
   upstream v2 notification payloads the envelope defines:
   ThreadStatusChangedNotification (ThreadStatus tag="type"
   camelCase, active carries ThreadActiveFlag list),
   ThreadGoalUpdated/ClearedNotification (ThreadGoal status
   camelCase closed, i64 counters), ThreadSettingsUpdated
   Notification (ThreadSettings: AskForApproval kebab-case
   with granular snake_case fields, ApprovalsReviewer
   guardian_subagent alias rendering auto_review,
   SandboxPolicy tag, ActivePermissionProfile,
   CollaborationMode ModeKind snake_case with legacy aliases
   rendering default, MultiAgentMode camelCase with the
   none/custom wire forms, ReasoningSummary/Personality
   lowercase closed), TurnModerationMetadataNotification
   (metadata is an opaque JsonValue, null legitimate),
   ModelSafetyBufferingUpdatedNotification,
   ThreadRealtimeStartedNotification
   (RealtimeConversationVersion snake_case v1/v2/v3) and
   ThreadRealtimeOutputAudioDeltaNotification (audio chunk
   sampleRate u32 / numChannels u16 / samplesPerChannel
   Option<u32>).  The envelope previously carried these
   arms as Object_specs, and normalize_specs checks
   presence/defaults/duplicates but not the type of a
   present field, so a forged status tag, goal status,
   approvalPolicy, sandboxPolicy, buffering flag, realtime
   version or audio rate decoded as typed wire (fail-open
   on the thread-state and settings surfaces).  These
   decoders type-check every present field, keep closed
   enums closed, error on duplicate known fields, ignore
   unknown fields, read Option fields absent-or-null as
   None and fill serde defaults, matching upstream serde;
   rendered shapes keep the envelope's normalized form
   (Option fields render null).  Split out of
   codex_app_server_common_envelope_codecs at its
   2000-line cap.
   ococ overlap (registered only, per standing rule):
   ococ has no codex app-server notification surface;
   nothing reused. *)

module J = Codex_json
module V = Codex_app_server_v2_strict_field_validators
module Mcp_wire = Codex_app_server_v2_exec_policy_mcp_codecs

let ( let* ) = Result.bind

let require_object = function
  | J.Object _ as json -> Ok json
  | J.Null -> Error "invalid type: null, expected struct"
  | _ -> Error "invalid type, expected struct"

(* Option<T> field rendered as null when absent-or-null. *)
let opt_field json name =
  match J.find name json with
  | Some value -> (name, value)
  | None -> (name, J.Null)

let req_field json name = (name, Option.get (J.find name json))

let check_req_bool_field json name =
  match J.find name json with
  | Some (J.Bool _) -> Ok ()
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a boolean")

let check_req_i64_field json name =
  match J.find name json with
  | Some value -> (
      match J.as_int64 value with
      | Some _ -> Ok ()
      | None -> Error ("invalid type for " ^ name ^ ", expected i64"))
  | None -> Error ("missing field `" ^ name ^ "`")

let integer_spelling text =
  let digits =
    if String.length text > 0 && text.[0] = '-' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  String.length digits > 0
  && (digits = "0" || digits.[0] <> '0')
  && String.for_all (fun c -> c >= '0' && c <= '9') digits

let check_unsigned_field json name max label =
  match J.find name json with
  | Some (J.Number text) -> (
      match Int64.of_string_opt text with
      | Some value
        when integer_spelling text && value >= 0L && value <= max ->
          Ok ()
      | _ -> Error ("invalid type for " ^ name ^ ", expected " ^ label))
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected " ^ label)

(* ---- ThreadStatusChanged ---- *)

let thread_status_of_json json =
  let* json = require_object json in
  let* () = V.validate_no_duplicate_fields json [ "type"; "activeFlags" ] in
  match J.find "type" json with
  | Some (J.String ("notLoaded" | "idle" | "systemError" as tag)) ->
      Ok (J.Object [ ("type", J.String tag) ])
  | Some (J.String "active") ->
      let* () =
        match J.find "activeFlags" json with
        | Some (J.Array flags)
          when List.for_all
                 (function
                   | J.String ("waitingOnApproval" | "waitingOnUserInput") ->
                       true
                   | _ -> false)
                 flags ->
            Ok ()
        | None -> Error "missing field `activeFlags`"
        | Some _ ->
            Error
              "invalid type for activeFlags, expected a sequence of \
               ThreadActiveFlag"
      in
      Ok
        (J.Object
           [ ("type", J.String "active"); req_field json "activeFlags" ])
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"
  | Some _ -> Error "invalid type for type, expected a string"

let thread_status_changed_params_of_json json =
  let* json = require_object json in
  let* () = V.validate_no_duplicate_fields json [ "threadId"; "status" ] in
  let* () = V.check_req_string_field json "threadId" in
  match J.find "status" json with
  | Some status ->
      let* status = thread_status_of_json status in
      Ok (J.Object [ req_field json "threadId"; ("status", status) ])
  | None -> Error "missing field `status`"

(* ---- ThreadGoalUpdated / Cleared ---- *)

let thread_goal_status_variants =
  [ "active"; "paused"; "blocked"; "usageLimited"; "budgetLimited";
    "complete" ]

let thread_goal_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "threadId"; "objective"; "status"; "tokenBudget"; "tokensUsed";
        "timeUsedSeconds"; "createdAt"; "updatedAt" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "threadId";
        V.check_req_string_field json "objective";
        V.check_req_enum_field json "status" thread_goal_status_variants;
        V.check_opt_i64_field json "tokenBudget";
        check_req_i64_field json "tokensUsed";
        check_req_i64_field json "timeUsedSeconds";
        check_req_i64_field json "createdAt";
        check_req_i64_field json "updatedAt" ]
  in
  Ok
    (J.Object
       [ req_field json "threadId"; req_field json "objective";
         req_field json "status"; opt_field json "tokenBudget";
         req_field json "tokensUsed"; req_field json "timeUsedSeconds";
         req_field json "createdAt"; req_field json "updatedAt" ])

let thread_goal_updated_params_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json [ "threadId"; "turnId"; "goal" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "threadId";
        V.check_opt_string_field json "turnId" ]
  in
  match J.find "goal" json with
  | Some goal ->
      let* goal = thread_goal_of_json goal in
      Ok
        (J.Object
           [ req_field json "threadId"; opt_field json "turnId";
             ("goal", goal) ])
  | None -> Error "missing field `goal`"

let thread_goal_cleared_params_of_json json =
  let* json = require_object json in
  let* () = V.validate_no_duplicate_fields json [ "threadId" ] in
  let* () = V.check_req_string_field json "threadId" in
  Ok (J.Object [ req_field json "threadId" ])

(* ---- ThreadSettingsUpdated ---- *)

let normalize_approval_policy json =
  match J.find "approvalPolicy" json with
  | None -> Error "missing field `approvalPolicy`"
  | Some (J.Object [ ("granular", granular) ]) ->
      let* () = V.validate_ask_for_approval_value (Option.get (J.find "approvalPolicy" json)) in
      let bool_or_false name =
        match J.find name granular with
        | Some (J.Bool _ as value) -> value
        | _ -> J.Bool false
      in
      Ok
        (J.Object
           [ ( "granular",
               J.Object
                 [ ("sandbox_approval", bool_or_false "sandbox_approval");
                   ("rules", bool_or_false "rules");
                   ("skill_approval", bool_or_false "skill_approval");
                   ( "request_permissions",
                     bool_or_false "request_permissions" );
                   ("mcp_elicitations", bool_or_false "mcp_elicitations") ]
             ) ])
  | Some value ->
      let* () = V.validate_ask_for_approval_value value in
      Ok value

let normalize_approvals_reviewer json =
  match J.find "approvalsReviewer" json with
  | Some (J.String "guardian_subagent") -> Ok (J.String "auto_review")
  | Some (J.String ("user" | "auto_review" as value)) ->
      Ok (J.String value)
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `approvalsReviewer`"
  | Some _ ->
      Error "invalid type for approvalsReviewer, expected a string"

let normalize_sandbox_policy json =
  match J.find "sandboxPolicy" json with
  | None -> Error "missing field `sandboxPolicy`"
  | Some policy ->
      let* _ = Mcp_wire.sandbox_policy_of_json policy in
      Ok policy

let normalize_active_permission_profile json =
  match J.find "activePermissionProfile" json with
  | None -> Error "missing field `activePermissionProfile`"
  | Some J.Null -> Ok J.Null
  | Some ((J.Object _) as profile) ->
      let* () =
        V.validate_no_duplicate_fields profile [ "id"; "extends" ]
      in
      let* () =
        V.validate_all
          [ V.check_req_string_field profile "id";
            V.check_opt_string_field profile "extends" ]
      in
      Ok
        (J.Object
           [ req_field profile "id"; opt_field profile "extends" ])
  | Some _ ->
      Error "invalid type for activePermissionProfile, expected a struct"

let normalize_disabled_plugin_ids json =
  match J.find "disabledPluginIds" json with
  | None -> Ok (J.Array [])
  | Some (J.Array items)
    when List.for_all (fun item -> J.as_string item <> None) items ->
      Ok (J.Array items)
  | Some _ ->
      Error
        "invalid type for disabledPluginIds, expected a sequence of strings"

let normalize_environments json =
  match J.find "environments" json with
  | None | Some J.Null -> Ok J.Null
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (J.Array (List.rev acc))
        | item :: rest ->
            let* item = require_object item in
            let* () =
              V.validate_no_duplicate_fields item
                [ "environmentId"; "cwd"; "runtimeWorkspaceRoots" ]
            in
            let* () =
              V.validate_all
                [ V.check_req_string_field item "environmentId";
                  V.check_req_string_field item "cwd";
                  V.check_req_string_array_field item
                    "runtimeWorkspaceRoots" ]
            in
            go
              (J.Object
                 [ req_field item "environmentId"; req_field item "cwd";
                   req_field item "runtimeWorkspaceRoots" ]
               :: acc)
              rest
      in
      go [] items
  | Some _ -> Error "invalid type for environments, expected a sequence"

let normalize_collaboration_mode json =
  match J.find "collaborationMode" json with
  | None -> Error "missing field `collaborationMode`"
  | Some ((J.Object _) as mode_json) ->
      let* () =
        V.validate_no_duplicate_fields mode_json [ "mode"; "settings" ]
      in
      let* mode =
        match J.find "mode" mode_json with
        | Some (J.String "plan") -> Ok (J.String "plan")
        | Some
            (J.String
               ("default" | "code" | "pair_programming" | "execute"
               | "custom")) ->
            Ok (J.String "default")
        | Some (J.String other) ->
            Error ("unknown variant `" ^ other ^ "`")
        | None -> Error "missing field `mode`"
        | Some _ -> Error "invalid type for mode, expected a string"
      in
      (match J.find "settings" mode_json with
       | Some ((J.Object _) as settings) ->
           let* () =
             V.validate_no_duplicate_fields settings
               [ "model"; "reasoning_effort"; "developer_instructions" ]
           in
           let* () =
             V.validate_all
               [ V.check_req_string_field settings "model";
                 V.check_opt_string_field settings "reasoning_effort";
                 V.check_opt_string_field settings
                   "developer_instructions" ]
           in
           Ok
             (J.Object
                [ ("mode", mode);
                  ( "settings",
                    J.Object
                      [ req_field settings "model";
                        opt_field settings "reasoning_effort";
                        opt_field settings "developer_instructions" ] ) ])
       | None -> Error "missing field `settings`"
       | Some _ -> Error "invalid type for settings, expected a struct")
  | Some _ ->
      Error "invalid type for collaborationMode, expected a struct"

let normalize_multi_agent_mode json =
  match J.find "multiAgentMode" json with
  | None -> Ok (J.String "explicitRequestOnly")
  | Some (J.String "none") ->
      Ok (J.Object [ ("custom", J.String "") ])
  | Some (J.String ("explicitRequestOnly" | "proactive" as value)) ->
      Ok (J.String value)
  | Some (J.Object [ ("custom", (J.String _ as hint)) ]) ->
      Ok (J.Object [ ("custom", hint) ])
  | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
  | Some _ -> Error "invalid type for multiAgentMode"

let thread_settings_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "disabledPluginIds"; "cwd"; "environments"; "approvalPolicy";
        "approvalsReviewer"; "sandboxPolicy"; "activePermissionProfile";
        "model"; "modelProvider"; "serviceTier"; "effort"; "summary";
        "collaborationMode"; "multiAgentMode"; "personality" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "cwd";
        V.check_req_string_field json "model";
        V.check_req_string_field json "modelProvider";
        V.check_opt_string_field json "serviceTier";
        V.check_opt_string_field json "effort";
        V.check_opt_enum_field json "summary"
          [ "auto"; "concise"; "detailed"; "none" ];
        V.check_opt_enum_field json "personality"
          [ "none"; "friendly"; "pragmatic" ] ]
  in
  let* disabled_plugin_ids = normalize_disabled_plugin_ids json in
  let* environments = normalize_environments json in
  let* approval_policy = normalize_approval_policy json in
  let* approvals_reviewer = normalize_approvals_reviewer json in
  let* sandbox_policy = normalize_sandbox_policy json in
  let* active_permission_profile =
    normalize_active_permission_profile json
  in
  let* collaboration_mode = normalize_collaboration_mode json in
  let* multi_agent_mode = normalize_multi_agent_mode json in
  Ok
    (J.Object
       [ ("disabledPluginIds", disabled_plugin_ids);
         req_field json "cwd"; ("environments", environments);
         ("approvalPolicy", approval_policy);
         ("approvalsReviewer", approvals_reviewer);
         ("sandboxPolicy", sandbox_policy);
         ("activePermissionProfile", active_permission_profile);
         req_field json "model"; req_field json "modelProvider";
         opt_field json "serviceTier"; opt_field json "effort";
         opt_field json "summary";
         ("collaborationMode", collaboration_mode);
         ("multiAgentMode", multi_agent_mode);
         opt_field json "personality" ])

let thread_settings_updated_params_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json [ "threadId"; "threadSettings" ]
  in
  let* () = V.check_req_string_field json "threadId" in
  match J.find "threadSettings" json with
  | Some settings ->
      let* settings = thread_settings_of_json settings in
      Ok
        (J.Object
           [ req_field json "threadId"; ("threadSettings", settings) ])
  | None -> Error "missing field `threadSettings`"

(* ---- TurnModerationMetadata ---- *)

let turn_moderation_metadata_params_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "threadId"; "turnId"; "metadata" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "threadId";
        V.check_req_string_field json "turnId" ]
  in
  match J.find "metadata" json with
  | Some metadata ->
      Ok
        (J.Object
           [ req_field json "threadId"; req_field json "turnId";
             ("metadata", metadata) ])
  | None -> Error "missing field `metadata`"

(* ---- ModelSafetyBufferingUpdated ---- *)

let model_safety_buffering_updated_params_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "threadId"; "turnId"; "model"; "useCases"; "reasons";
        "showBufferingUi"; "fasterModel" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "threadId";
        V.check_req_string_field json "turnId";
        V.check_req_string_field json "model";
        V.check_req_string_array_field json "useCases";
        V.check_req_string_array_field json "reasons";
        check_req_bool_field json "showBufferingUi";
        V.check_opt_string_field json "fasterModel" ]
  in
  Ok
    (J.Object
       [ req_field json "threadId"; req_field json "turnId";
         req_field json "model"; req_field json "useCases";
         req_field json "reasons"; req_field json "showBufferingUi";
         opt_field json "fasterModel" ])

(* ---- ThreadRealtimeStarted ---- *)

let thread_realtime_started_params_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "threadId"; "realtimeSessionId"; "version" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "threadId";
        V.check_opt_string_field json "realtimeSessionId";
        V.check_req_enum_field json "version" [ "v1"; "v2"; "v3" ] ]
  in
  Ok
    (J.Object
       [ req_field json "threadId";
         opt_field json "realtimeSessionId"; req_field json "version" ])

(* ---- ThreadRealtimeOutputAudioDelta ---- *)

let thread_realtime_audio_chunk_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "data"; "sampleRate"; "numChannels"; "samplesPerChannel";
        "itemId" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "data";
        check_unsigned_field json "sampleRate" 4294967295L "u32";
        check_unsigned_field json "numChannels" 65535L "u16";
        V.check_opt_u32_field json "samplesPerChannel";
        V.check_opt_string_field json "itemId" ]
  in
  Ok
    (J.Object
       [ req_field json "data"; req_field json "sampleRate";
         req_field json "numChannels";
         opt_field json "samplesPerChannel"; opt_field json "itemId" ])

let thread_realtime_output_audio_delta_params_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json [ "threadId"; "audio" ]
  in
  let* () = V.check_req_string_field json "threadId" in
  match J.find "audio" json with
  | Some audio ->
      let* audio = thread_realtime_audio_chunk_of_json audio in
      Ok (J.Object [ req_field json "threadId"; ("audio", audio) ])
  | None -> Error "missing field `audio`"
