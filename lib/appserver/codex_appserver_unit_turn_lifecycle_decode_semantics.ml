(* Unit-test transcription round 3 (appserver line): turn
   lifecycle params + approval-channel wire, semantic 1:1 from
   upstream app-server-protocol/src/protocol/v2/turn.rs
   (TurnStartParams / TurnSteerParams / TurnInterruptParams /
   UserInput / AdditionalContextEntry / CyberAccessProgram),
   v2/shared.rs (AskForApproval kebab-case, ApprovalsReviewer)
   and v2/permissions.rs (SandboxPolicy), plus
   bespoke_event_handling.rs approval response mapping
   (CommandExecutionApprovalDecision amendment arm).

   Lion four-class: pure semantic = serde decode of the three
   turn arms (required vs optional-nullable vs double-option
   serviceTier, closed enums, string maps/arrays, environments
   entries, UserInput variants) and the approval decision
   wire; mock IO = in-process session probes in
   codex_selftest.ml (thread/start then malformed turn/start
   must not start a turn or move sticky settings);
   blocked = live model execution behind a valid turn/start
   and the 14 native census arms (13 windows / 1 macOS,
   cfg re-audited this round, none fake-converted);
   implementation detail = serde error positions.

   Fail-open found by transcription: handle_turn_start read
   the sticky overrides straight off the raw params, so a
   wrong-typed or unknown-variant approvalPolicy /
   approvalsReviewer / sandboxPolicy / permissions / cwd /
   environments was silently dropped and the turn executed
   under the previous (possibly looser) approval and sandbox
   settings; wrong-typed threadId / expectedTurnId / turnId /
   clientUserMessageId / model conflated with missing or
   dropped on all three arms; a non-object params collapsed
   to {}.  On the approval wire, amendment_command
   filter_map-dropped non-string words, so a malformed
   execpolicy amendment ["git",42] approved as ["git"]
   instead of failing the approval upstream (Vec<String>
   decode error -> fail_exec_approval).

   Decisions transcribed here (reusing the round-81 settings
   validators for approvalPolicy / sandboxPolicy /
   environments / collaborationMode / multiAgentMode), wired
   fail-closed in codex_server.ml before thread load, sticky
   override application or turn execution, and in
   codex_appserver_client_approval_channel.ml; negative
   probes resident in codex_selftest.ml.  toolOutput.output /
   kind inner shapes and outputSchema (Option<JsonValue>,
   any JSON) stay behind these decisions.  ococ overlap:
   none (no app-server turn surface); registered only. *)

module J = Codex_json
module W =
  Codex_appserver_thread_lifecycle_list_settings_production_wiring_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/turn.rs", 0);
    ("app-server-protocol/src/protocol/v2/shared.rs", 0);
    ("app-server-protocol/src/protocol/v2/permissions.rs", 0);
    ("app-server/src/bespoke_event_handling.rs", 0);
    ("app-server/src/request_processors/turn_processor.rs", 0);
  ]

let ( let* ) = Result.bind
let ignore_result result = Result.map (fun _ -> ()) result

(* Option<HashMap<String,String>> (responsesapi metadata):
   absent/null is None; a non-object or a non-string value
   rejects instead of dropping the entry. *)
let optional_string_map params name =
  match J.find name params with
  | None | Some J.Null -> Ok ()
  | Some (J.Object fields) ->
      if
        List.for_all
          (function _, J.String _ -> true | _ -> false)
          fields
      then Ok ()
      else Error (W.type_error name "a string")
  | Some _ -> Error (W.type_error name "a map")

(* Option<HashMap<String, AdditionalContextEntry>>: each entry
   is {value: String, kind: untrusted|application,
   name: Option<String>}; a malformed entry rejects at decode
   instead of defaulting value="" / kind=untrusted. *)
let optional_additional_context params =
  match J.find "additionalContext" params with
  | None | Some J.Null -> Ok ()
  | Some (J.Object fields) ->
      let rec go = function
        | [] -> Ok ()
        | (_, (J.Object _ as entry)) :: rest ->
            let* _ = W.required_string entry "value" in
            let* _ =
              W.required_enum entry "kind" [ "untrusted"; "application" ]
            in
            let* _ = W.optional_string entry "name" in
            go rest
        | _ :: _ ->
            Error
              (W.type_error "additionalContext"
                 "struct AdditionalContextEntry")
      in
      go fields
  | Some _ -> Error (W.type_error "additionalContext" "a map")

(* UserInput variants (turn.rs): text{text, textElements?},
   image{url?/fileId?, detail?}, localImage{path, detail?},
   audio{url?/fileId?}, localAudio{path}, skill{name,path},
   mention{name,path}.  Wrong-typed required fields are type
   errors, never missing; unknown type rejects. *)
let user_input_error = function
  | J.Object _ as item -> (
      match J.find "type" item with
      | Some (J.String "text") ->
          let* _ = W.required_string item "text" in
          (match J.find "textElements" item with
          | None | Some (J.Array _) -> Ok ()
          | Some _ -> Error (W.type_error "textElements" "a sequence"))
      | Some (J.String ("image" | "audio")) ->
          let* _ = W.optional_string item "url" in
          ignore_result (W.optional_string item "fileId")
      | Some (J.String ("localImage" | "localAudio")) ->
          ignore_result (W.required_string item "path")
      | Some (J.String ("skill" | "mention")) ->
          let* _ = W.required_string item "name" in
          ignore_result (W.required_string item "path")
      | Some (J.String other) ->
          Error
            (Printf.sprintf "unknown variant `%s` for `type`" other)
      | Some _ -> Error (W.type_error "type" "a string")
      | None -> Error "missing field `type`")
  | _ -> Error (W.type_error "input" "struct UserInput")

(* input: Vec<UserInput>, required on turn/start and
   turn/steer. *)
let input_error params =
  match J.find "input" params with
  | None -> Error "missing field `input`"
  | Some (J.Array items) ->
      let rec go = function
        | [] -> Ok ()
        | item :: rest ->
            let* () = user_input_error item in
            go rest
      in
      go items
  | Some _ -> Error (W.type_error "input" "a sequence")

let effort_error params =
  match W.optional_string params "effort" with
  | Ok (Some "") ->
      Error (W.type_error "effort" "a non-empty string")
  | Ok _ -> Ok ()
  | Error message -> Error message

(* TurnStartParams decode over the params object.  Field
   order mirrors the struct declaration so the first decode
   error matches upstream's. *)
let turn_start_of_params params =
  let* _ = W.required_string params "threadId" in
  let* _ = W.optional_string_array params "disabledPluginIds" in
  let* _ = W.optional_string params "clientUserMessageId" in
  let* () = input_error params in
  let* _ = W.optional_string params "turnTrigger" in
  let* _ = W.optional_string params "parentTurnId" in
  let* _ = W.optional_string params "rootTurnId" in
  let* () =
    match J.find "toolOutput" params with
    | None | Some J.Null -> Ok ()
    | Some (J.Object _ as tool_output) ->
        let* _ = W.required_string tool_output "name" in
        let* _ = W.optional_string tool_output "namespace" in
        ignore_result (W.defaulted_bool tool_output "retain")
    | Some _ ->
        Error (W.type_error "toolOutput" "struct TurnToolOutput")
  in
  let* () = optional_string_map params "responsesapiClientMetadata" in
  let* () =
    optional_string_map params "responsesapiClientMetadataPatch"
  in
  let* () = optional_additional_context params in
  let* () =
    match J.find "environments" params with
    | None | Some J.Null -> Ok ()
    | Some value -> W.environments_error value
  in
  let* _ = W.optional_string params "cwd" in
  let* _ = W.optional_string_array params "runtimeWorkspaceRoots" in
  let* () = W.optional_approval_policy params "approvalPolicy" in
  let* _ =
    W.optional_enum params "approvalsReviewer"
      W.approvals_reviewer_variants
  in
  let* () = W.optional_sandbox_policy params "sandboxPolicy" in
  let* _ = W.optional_string params "permissions" in
  let* _ = W.optional_string params "model" in
  let* _ = W.double_option_string params "serviceTier" in
  let* _ = W.optional_string params "serviceTierForTurn" in
  let* () = effort_error params in
  let* _ =
    W.optional_enum params "summary"
      [ "auto"; "concise"; "detailed"; "none" ]
  in
  let* _ =
    W.optional_enum params "personality"
      [ "none"; "friendly"; "pragmatic" ]
  in
  let* () =
    match J.find "collaborationMode" params with
    | None | Some J.Null -> Ok ()
    | Some value -> W.collaboration_mode_error value
  in
  let* () =
    match J.find "multiAgentMode" params with
    | None | Some J.Null -> Ok ()
    | Some value -> W.multi_agent_mode_error value
  in
  ignore_result
    (W.optional_enum params "cyberAccessProgram"
       [ "standard"; "daybreakBlue"; "daybreakRed" ])

(* TurnSteerParams: threadId / clientUserMessageId? / input /
   metadata maps / additionalContext / expectedTurnId. *)
let turn_steer_of_params params =
  let* _ = W.required_string params "threadId" in
  let* _ = W.optional_string params "clientUserMessageId" in
  let* () = input_error params in
  let* () = optional_string_map params "responsesapiClientMetadata" in
  let* () =
    optional_string_map params "responsesapiClientMetadataPatch"
  in
  let* () = optional_additional_context params in
  ignore_result (W.required_string params "expectedTurnId")

(* TurnInterruptParams { threadId, turnId }. *)
let turn_interrupt_of_params params =
  let* _ = W.required_string params "threadId" in
  ignore_result (W.required_string params "turnId")

(* Raw params value: a non-object is the serde struct error,
   absent params is the missing-field error, never {}. *)
let of_raw decode = function
  | Some (J.Object _ as params) -> decode params
  | Some _ -> Error (W.type_error "params" "an object")
  | None -> Error "missing field `threadId`"

let turn_start_of_raw params = of_raw turn_start_of_params params
let turn_steer_of_raw params = of_raw turn_steer_of_params params

let turn_interrupt_of_raw params =
  of_raw turn_interrupt_of_params params
