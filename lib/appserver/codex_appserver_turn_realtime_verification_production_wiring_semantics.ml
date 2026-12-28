(* Completeness deepening round 82 (appserver line, dispatch
   round 81): blocked-arm re-audit plus turn-settings /
   compact / guardian-approve / background-terminal-terminate /
   realtime / user-verification production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows, junction test repeats cfg(windows)), process-exec
   console exit (1, cfg(windows) on the test), managed
   preferences (1, cfg(target_os = "macos") on test and
   loader), feedback sandbox log (1, cfg(target_os =
   "windows") on test and helper), permission validation
   before provisioning (5, cfg(target_os = "windows") on the
   fn).  All fourteen stay Blocked (13 windows / 1 macOS);
   none is fake-converted and the rescan criteria in the
   verdict registry are unchanged.

   Wiring layer: these production arms were fail-open at
   decode (serde derive in app-server-protocol
   v2/{turn,thread,realtime,realtime_history,
   user_verification,shared}.rs runs before any processor
   body upstream, so a wrong-typed field rejects before
   thread loads, session checks and side effects):
   - turn/settings/update conflated wrong-typed threadId /
     turnId with missing, silently preserved on wrong-typed
     model / effort / summary / serviceTier / approvalsReviewer
     (unknown summary/reviewer variants included, empty effort
     included), filter_map-dropped malformed environments
     entries (missing environmentId/cwd, non-string
     runtimeWorkspaceRoots) and read an explicit environments
     [] (clear the selection) as absent (preserve).
   - thread/compact/start conflated a wrong-typed threadId
     with a missing one; thread/approveGuardianDeniedAction
     decoded the event before the required threadId and read
     a missing event as null; backgroundTerminals/terminate
     read a missing/wrong-typed processId as "" and reported
     an i32 parse failure instead of the decode failure, and
     never required threadId before the parse.
   - thread/realtime/start never required outputModality,
     read wrong-typed optional bools/strings as absent (so
     includeStartupContext / delegationAckFiller guards could
     be bypassed by mistyping), accepted unknown
     version / codexResponseHandoffMode variants, malformed
     initialItems (unknown role, missing text),
     codexResponseHandoffChannelPrefixes entries and
     transport shapes (unknown type, webrtc without sdp,
     existingCall without callId, wrong-typed
     useVoiceBackendObserver / backendReasoningStatus).
   - thread/realtime/appendAudio|appendText|appendSpeech|stop
     never decoded audio/text/role at all, answering
     no-active-session (or empty success) for malformed
     payloads; realtime/list dropped wrong-typed
     sessionId/order/cursor/limit and the i64/u64 position
     bounds, widening the history read.
   - userVerification/status|enroll|delete ignored params
     although the params structs are closed
     (deny_unknown_fields, no fields); verify ignored
     unknown fields on its closed struct.
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml and
   codex_appserver_account_marketplace_processors.ml,
   negative probes resident in codex_selftest.ml.  Live turn
   step publication, compaction summarization, realtime
   transport and native verification stay behind these
   decisions (registered, not fake-wired).  ococ overlap:
   none beyond generic JSON shapes; registered, no code
   copied. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/turn.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/realtime.rs", 0);
    ("app-server-protocol/src/protocol/v2/realtime_history.rs", 0);
    ("app-server-protocol/src/protocol/v2/user_verification.rs", 0);
    ("app-server-protocol/src/protocol/v2/shared.rs", 0);
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ("app-server/src/request_processors/thread_processor.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let ( let* ) = Result.bind

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let optional_bool params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a boolean")

(* #[serde(default)] bool: absent is false, null/wrong type
   rejects instead of reading as false. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let optional_enum params name variants =
  let* value = optional_string params name in
  match value with
  | None -> Ok None
  | Some value ->
      if List.mem value variants then Ok (Some value)
      else
        Error
          (Printf.sprintf "unknown variant `%s` for `%s`" value name)

let required_enum params name variants =
  let* value = required_string params name in
  if List.mem value variants then Ok value
  else Error (Printf.sprintf "unknown variant `%s` for `%s`" value name)

let string_array_of name items =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | J.String value :: rest -> go (value :: acc) rest
    | _ :: _ -> Error (type_error name "a string")
  in
  go [] items

let optional_string_array params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) ->
      let* values = string_array_of name items in
      Ok (Some values)
  | Some _ -> Error (type_error name "a sequence")

(* Double-option string (deserialize_double_option): absent
   preserves, null clears, a string sets; any other type
   rejects. *)
let double_option_string params name =
  match J.find name params with
  | None -> Ok None
  | Some J.Null -> Ok (Some None)
  | Some (J.String value) -> Ok (Some (Some value))
  | Some _ -> Error (type_error name "a string")

let int_in_range name lo hi = function
  | J.Number text -> (
      match Int64.of_string_opt text with
      | Some value when value >= lo && value <= hi -> Ok value
      | _ -> Error (type_error name "an integer in range"))
  | _ -> Error (type_error name "an integer in range")

let optional_int params name lo hi label =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some value -> (
      match int_in_range name lo hi value with
      | Ok parsed -> Ok (Some parsed)
      | Error _ -> Error (type_error name label))

let optional_u32 params name =
  optional_int params name 0L 4294967295L "u32"

let optional_u64 params name =
  (* JSON numbers past i64 max cannot be represented by the
     local parser either; reject rather than wrap. *)
  optional_int params name 0L Int64.max_int "u64"

let optional_i64 params name =
  optional_int params name Int64.min_int Int64.max_int "i64"

let approvals_reviewer_variants = [ "user"; "auto_review"; "guardian_subagent" ]
let summary_variants = [ "auto"; "concise"; "detailed"; "none" ]
let conversation_role_variants = [ "user"; "developer"; "assistant" ]

type turn_environment = {
  environment_id : string;
  cwd : string;
  runtime_workspace_roots : string list;
}

(* turn/settings/update (TurnSettingsUpdateParams,
   deny_unknown_fields checked by the existing semantics
   module): returns the decoded environments selection so
   [] (clear) stays distinct from absent/null (preserve). *)
let turn_settings_of_params params =
  let* _thread_id = required_string params "threadId" in
  let* _turn_id = required_string params "turnId" in
  let* _ =
    optional_enum params "approvalsReviewer" approvals_reviewer_variants
  in
  let* environments =
    match J.find "environments" params with
    | None | Some J.Null -> Ok None
    | Some (J.Array items) ->
        let rec go acc = function
          | [] -> Ok (Some (List.rev acc))
          | (J.Object _ as item) :: rest ->
              let* environment_id =
                required_string item "environmentId"
              in
              let* cwd = required_string item "cwd" in
              let* roots =
                optional_string_array item "runtimeWorkspaceRoots"
              in
              go
                ({
                   environment_id;
                   cwd;
                   runtime_workspace_roots =
                     Option.value roots ~default:[];
                 }
                :: acc)
                rest
          | _ :: _ -> Error (type_error "environments" "a struct")
        in
        go [] items
    | Some _ -> Error (type_error "environments" "a sequence")
  in
  let* _ = optional_string params "model" in
  let* effort = optional_string params "effort" in
  let* () =
    (* ReasoningEffort: any non-empty string (Custom), empty
       rejects with the upstream wording. *)
    match effort with
    | Some "" -> Error "reasoning_effort must not be empty"
    | _ -> Ok ()
  in
  let* _ = optional_enum params "summary" summary_variants in
  let* _ = double_option_string params "serviceTier" in
  Ok environments

(* thread/compact/start (ThreadCompactStartParams). *)
let compact_of_params params =
  let* _ = required_string params "threadId" in
  Ok ()

(* thread/approveGuardianDeniedAction: threadId and the raw
   event JsonValue are both required fields; the event body
   decode stays with the guardian event checker. *)
let approve_guardian_of_params params =
  let* _ = required_string params "threadId" in
  match J.find "event" params with
  | None -> Error "missing field `event`"
  | Some _ -> Ok ()

(* thread/backgroundTerminals/terminate: both ids required
   strings decode before the i32 process-id parse. *)
let background_terminate_of_params params =
  let* _ = required_string params "threadId" in
  required_string params "processId"

let transport_error = function
  | J.Object fields -> (
      match List.assoc_opt "type" fields with
      | Some (J.String "websocket") -> Ok ()
      | Some (J.String "webrtc") ->
          let* _ =
            required_string (J.Object fields) "sdp"
          in
          Ok ()
      | Some (J.String "existingCall") ->
          let* _ = required_string (J.Object fields) "callId" in
          let* _ =
            defaulted_bool (J.Object fields) "useVoiceBackendObserver"
          in
          Ok ()
      | Some (J.String other) ->
          Error
            (Printf.sprintf "unknown variant `%s` for `transport`" other)
      | Some _ -> Error (type_error "transport" "a tagged enum")
      | None -> Error "missing field `type` for `transport`")
  | _ -> Error (type_error "transport" "a tagged enum")

(* thread/realtime/start (ThreadRealtimeStartParams):
   outputModality is the one required enum; every optional
   guard field rejects wrong types instead of reading absent. *)
let realtime_start_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = optional_bool params "clientManagedHandoffs" in
  let* _ = optional_bool params "delegationAckFiller" in
  let* _ = optional_bool params "flushTranscriptTailOnSessionEnd" in
  let* _ = optional_bool params "codexResponsesAsItems" in
  let* _ = optional_string params "codexResponseItemPrefix" in
  let* _ =
    optional_enum params "codexResponseHandoffMode"
      [ "thinking"; "commentary"; "bemTags" ]
  in
  let* _ = defaulted_bool params "backendReasoningStatus" in
  let* () =
    match J.find "codexResponseHandoffChannelPrefixes" params with
    | None | Some J.Null -> Ok ()
    | Some (J.Object channels) ->
        let rec go = function
          | [] -> Ok ()
          | (_channel, J.Array items) :: rest ->
              let* _ =
                string_array_of "codexResponseHandoffChannelPrefixes"
                  items
              in
              go rest
          | _ :: _ ->
              Error
                (type_error "codexResponseHandoffChannelPrefixes"
                   "a sequence")
        in
        go channels
    | Some _ ->
        Error (type_error "codexResponseHandoffChannelPrefixes" "a map")
  in
  let* _ = optional_string params "model" in
  let* _ = required_enum params "outputModality" [ "text"; "audio" ] in
  let* _ = optional_bool params "includeStartupContext" in
  let* () =
    match J.find "initialItems" params with
    | None | Some J.Null -> Ok ()
    | Some (J.Array items) ->
        let rec go = function
          | [] -> Ok ()
          | (J.Object _ as item) :: rest ->
              let* _ =
                required_enum item "role" conversation_role_variants
              in
              let* _ = required_string item "text" in
              go rest
          | _ :: _ -> Error (type_error "initialItems" "a struct")
        in
        go items
    | Some _ -> Error (type_error "initialItems" "a sequence")
  in
  let* _ = optional_string params "realtimeStartInstructions" in
  let* _ = optional_string params "realtimeEndInstructions" in
  let* _ = double_option_string params "prompt" in
  let* _ = optional_string params "realtimeSessionId" in
  let* _ = optional_string params "voiceSessionId" in
  let* () =
    match J.find "transport" params with
    | None | Some J.Null -> Ok ()
    | Some transport -> transport_error transport
  in
  let* _ = optional_enum params "version" [ "v1"; "v2"; "v3" ] in
  Ok ()

(* thread/realtime/appendAudio: the audio chunk decodes
   before the no-active-session check. *)
let realtime_append_audio_of_params params =
  let* _ = required_string params "threadId" in
  match J.find "audio" params with
  | None -> Error "missing field `audio`"
  | Some (J.Object _ as audio) ->
      let* _ = required_string audio "data" in
      let* () =
        match J.find "sampleRate" audio with
        | None -> Error "missing field `sampleRate`"
        | Some value -> (
            match int_in_range "sampleRate" 0L 4294967295L value with
            | Ok _ -> Ok ()
            | Error _ -> Error (type_error "sampleRate" "u32"))
      in
      let* () =
        match J.find "numChannels" audio with
        | None -> Error "missing field `numChannels`"
        | Some value -> (
            match int_in_range "numChannels" 0L 65535L value with
            | Ok _ -> Ok ()
            | Error _ -> Error (type_error "numChannels" "u16"))
      in
      let* _ = optional_u32 audio "samplesPerChannel" in
      let* _ = optional_string audio "itemId" in
      Ok ()
  | Some _ -> Error (type_error "audio" "a struct")

(* thread/realtime/appendText: role is #[serde(default)]
   ConversationTextRole, so null/unknown rejects. *)
let realtime_append_text_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = required_string params "text" in
  match J.find "role" params with
  | None -> Ok ()
  | Some (J.String role) ->
      if List.mem role conversation_role_variants then Ok ()
      else
        Error (Printf.sprintf "unknown variant `%s` for `role`" role)
  | Some _ -> Error (type_error "role" "a string")

let realtime_append_speech_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = required_string params "text" in
  Ok ()

let realtime_stop_of_params params =
  let* _ = required_string params "threadId" in
  Ok ()

(* thread/realtime/list (ThreadRealtimeListParams): bounds
   and order decode before the thread load. *)
let realtime_list_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = optional_string params "sessionId" in
  let* _ = optional_i64 params "fromObservedAtMs" in
  let* _ = optional_i64 params "toObservedAtMs" in
  let* _ =
    optional_enum params "order" [ "observedAt"; "position" ]
  in
  let* _ = optional_u64 params "afterPosition" in
  let* _ = optional_string params "eventId" in
  let* _ = optional_string params "cursor" in
  let* _ = optional_u32 params "limit" in
  let* _ = optional_u64 params "snapshotEnd" in
  let* _ = optional_u64 params "requiredThroughPosition" in
  Ok ()

(* Closed params structs (deny_unknown_fields): any field
   outside [allowed] rejects, naming the first offender. *)
let closed_params_of_params ~allowed params =
  match params with
  | J.Object fields -> (
      match
        List.find_opt (fun (name, _) -> not (List.mem name allowed)) fields
      with
      | Some (name, _) ->
          Error (Printf.sprintf "unknown field `%s`" name)
      | None -> Ok ())
  | _ -> Error "invalid type: expected a struct"

(* userVerification/status|enroll|delete params are closed
   empty structs. *)
let user_verification_empty_of_params params =
  closed_params_of_params ~allowed:[] params

(* userVerification/verify params are a closed struct; the
   challenge/title/description value validation stays with
   the existing adapter check. *)
let user_verification_verify_fields_of_params params =
  closed_params_of_params
    ~allowed:[ "challenge"; "title"; "description" ]
    params
