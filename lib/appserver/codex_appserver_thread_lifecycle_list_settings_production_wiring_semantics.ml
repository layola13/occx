(* Completeness deepening round 81 (appserver line, dispatch
   round 80): blocked-arm re-audit plus thread lifecycle /
   list / read / settings / metadata / section-move / memory
   / read-state / turns-list / items-list production wiring.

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
   v2/{thread,memory,shared,permissions}.rs runs before any
   processor body upstream, so a wrong-typed field rejects
   before prediction guards, thread loads, filters and side
   effects):
   - thread/fork read every defaulted bool (ephemeral,
     experimentalPredictionMode/DisablePredictionMcp,
     attachToSource, excludeTurns, deferGoalContinuation) as
     false when wrong-typed, so the prediction/attach/
     ephemeral guards could be bypassed by mistyping; it
     dropped wrong-typed model/modelProvider/cwd/permissions/
     base/developer instructions, unknown sandbox /
     approvalsReviewer / approvalPolicy variants, non-string
     runtimeWorkspaceRoots entries (filter_map) and a
     wrong-typed config/serviceTier/path/threadSource.
   - thread/archive|unarchive|delete|unsubscribe and
     increment/decrement_elicitation conflated a wrong-typed
     threadId with a missing one; delete dropped a
     wrong-typed savedSideChatIds entirely.
   - thread/metadata/update ignored wrong-typed projectId /
     daybreakEnabled and read wrong-typed gitInfo fields (or
     a non-object gitInfo) as absent patch fields, answering
     success for a patch that never landed.
   - thread/section/move treated a missing sectionId as
     null (remove from section) although upstream sectionId
     is required-but-nullable, and dropped wrong-typed
     sectionId/beforeThreadId.
   - thread/settings/update conflated wrong-typed
     threadId with missing and silently preserved on
     wrong-typed model/cwd/permissions/effort/serviceTier,
     unknown approvalsReviewer/summary/personality variants,
     non-string disabledPluginIds entries, malformed
     environments / sandboxPolicy / approvalPolicy /
     collaborationMode / multiAgentMode shapes.
   - thread/list dropped wrong-typed filters instead of
     rejecting, widening the listing: defaulted bools,
     cursor/limit (negative/fractional limits clamped),
     included/excluded/modelProviders/originators entries,
     unknown sortKey/sortDirection/sourceKinds variants,
     archived, cwd filter entries and relation ids; the
     double-option sectionId/projectId null (unsectioned /
     unassigned only) was read as absent (every thread).
   - thread/read read a wrong-typed includeTurns as false;
     thread/readState/update proceeded (and bumped the
     revision) with a missing/wrong-typed expectedRevision
     or operation; thread/turns/list and thread/items/list
     read wrong-typed deferImages/cursor/limit/
     sortDirection/itemsView/turnId/deferOutput as absent
     and a malformed item-anchor cursor as no cursor;
     thread/memoryMode/set defaulted a missing/wrong-typed/
     unknown mode to enabled and memory/read conflated a
     wrong-typed threadId with a missing one.
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml, negative probes resident in
   codex_selftest.ml.  Live fork inheritance, list store
   scans, read-state persistence and native windows/macOS
   arms stay behind these decisions (registered, not
   fake-wired).  ococ overlap: none beyond generic JSON
   shapes; registered, no code copied. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/memory.rs", 0);
    ("app-server-protocol/src/protocol/v2/shared.rs", 0);
    ("app-server-protocol/src/protocol/v2/permissions.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread_data.rs", 0);
    ("app-server/src/request_processors/thread_processor.rs", 0);
    ("app-server/src/message_processor.rs", 0);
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

(* #[serde(default)] bool: absent is false, null/wrong type
   rejects instead of reading as false. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let optional_bool params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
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
  else
    Error (Printf.sprintf "unknown variant `%s` for `%s`" value name)

(* Option<Vec<String>>: a non-string entry rejects instead of
   being filter_map-dropped. *)
let optional_string_array params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error name "a string")
      in
      go [] items
  | Some _ -> Error (type_error name "a sequence")

let optional_enum_array params name variants =
  let* values = optional_string_array params name in
  match values with
  | None -> Ok None
  | Some values -> (
      match List.find_opt (fun v -> not (List.mem v variants)) values with
      | Some bad ->
          Error (Printf.sprintf "unknown variant `%s` for `%s`" bad name)
      | None -> Ok (Some values))

(* Option<u32>: negative, fractional or overflowing values
   reject instead of clamping to a page size. *)
let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number text) -> (
      match int_of_string_opt text with
      | Some value when value >= 0 && value <= 4294967295 ->
          Ok (Some value)
      | _ -> Error (type_error name "u32"))
  | Some _ -> Error (type_error name "u32")

(* Double-option string (deserialize_double_option): absent
   preserves, null clears/selects-none, a string sets; any
   other type rejects. *)
let double_option_string params name =
  match J.find name params with
  | None -> Ok None
  | Some J.Null -> Ok (Some None)
  | Some (J.String value) -> Ok (Some (Some value))
  | Some _ -> Error (type_error name "a string")

(* AskForApproval (shared.rs): "untrusted" | "on-request" |
   "never" | {"granular": {sandbox_approval, rules,
   skill_approval?, request_permissions?,
   mcp_elicitations}} with snake_case bool fields. *)
let approval_policy_error name = function
  | J.String ("untrusted" | "on-request" | "never") -> Ok ()
  | J.String other ->
      Error (Printf.sprintf "unknown variant `%s` for `%s`" other name)
  | J.Object [ ("granular", J.Object fields) ] ->
      let bool_field key required =
        match List.assoc_opt key fields with
        | Some (J.Bool _) -> Ok ()
        | Some _ -> Error (type_error key "a boolean")
        | None ->
            if required then
              Error (Printf.sprintf "missing field `%s`" key)
            else Ok ()
      in
      let* () = bool_field "sandbox_approval" true in
      let* () = bool_field "rules" true in
      let* () = bool_field "skill_approval" false in
      let* () = bool_field "request_permissions" false in
      bool_field "mcp_elicitations" true
  | _ -> Error (type_error name "AskForApproval")

let optional_approval_policy params name =
  match J.find name params with
  | None | Some J.Null -> Ok ()
  | Some value -> approval_policy_error name value

let approvals_reviewer_variants = [ "user"; "auto_review"; "guardian_subagent" ]
let sandbox_mode_variants =
  [ "read-only"; "workspace-write"; "danger-full-access" ]

(* SandboxPolicy (permissions.rs): tagged by "type" in
   camelCase; defaulted fields still reject wrong types, and
   the legacy readOnly access=restricted arm rejects with the
   upstream wording. *)
let sandbox_policy_error name = function
  | J.Object fields -> (
      let bool_field key =
        match List.assoc_opt key fields with
        | None | Some (J.Bool _) -> Ok ()
        | Some _ -> Error (type_error key "a boolean")
      in
      match List.assoc_opt "type" fields with
      | Some (J.String "dangerFullAccess") -> Ok ()
      | Some (J.String "readOnly") -> (
          let* () = bool_field "networkAccess" in
          match List.assoc_opt "access" fields with
          | None | Some J.Null -> Ok ()
          | Some (J.Object access_fields) -> (
              match List.assoc_opt "type" access_fields with
              | Some (J.String "fullAccess") -> Ok ()
              | Some (J.String "restricted") ->
                  Error
                    "readOnly.access is no longer supported; use \
                     permissionProfile for restricted reads"
              | Some (J.String other) ->
                  Error
                    (Printf.sprintf "unknown variant `%s` for `access`"
                       other)
              | _ -> Error (type_error "access" "LegacyReadOnlyAccess"))
          | Some _ -> Error (type_error "access" "LegacyReadOnlyAccess"))
      | Some (J.String "externalSandbox") -> (
          match List.assoc_opt "networkAccess" fields with
          | None | Some (J.String ("restricted" | "enabled")) -> Ok ()
          | Some (J.String other) ->
              Error
                (Printf.sprintf
                   "unknown variant `%s` for `networkAccess`" other)
          | Some _ -> Error (type_error "networkAccess" "a string"))
      | Some (J.String "workspaceWrite") ->
          let* () =
            match List.assoc_opt "writableRoots" fields with
            | None -> Ok ()
            | Some (J.Array items) ->
                if
                  List.for_all
                    (function J.String _ -> true | _ -> false)
                    items
                then Ok ()
                else Error (type_error "writableRoots" "a string")
            | Some _ -> Error (type_error "writableRoots" "a sequence")
          in
          let* () = bool_field "networkAccess" in
          let* () = bool_field "excludeTmpdirEnvVar" in
          bool_field "excludeSlashTmp"
      | Some (J.String other) ->
          Error (Printf.sprintf "unknown variant `%s` for `%s`" other name)
      | _ -> Error (Printf.sprintf "missing field `type` for `%s`" name))
  | _ -> Error (type_error name "SandboxPolicy")

let optional_sandbox_policy params name =
  match J.find name params with
  | None | Some J.Null -> Ok ()
  | Some value -> sandbox_policy_error name value

let ignore_result result = Result.map (fun _ -> ()) result

(* thread/fork (ThreadForkParams). *)
let fork_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = optional_bool params "useSearchMcp" in
  let* _ = defaulted_bool params "experimentalPredictionMode" in
  let* _ = defaulted_bool params "experimentalDisablePredictionMcp" in
  let* _ = optional_string params "lastTurnId" in
  let* _ = optional_string params "beforeTurnId" in
  let* _ = optional_string params "path" in
  let* _ = optional_string params "model" in
  let* _ = optional_string params "modelProvider" in
  let* _ = double_option_string params "serviceTier" in
  let* _ = optional_string params "cwd" in
  let* _ = optional_string_array params "runtimeWorkspaceRoots" in
  let* () = optional_approval_policy params "approvalPolicy" in
  let* _ =
    optional_enum params "approvalsReviewer" approvals_reviewer_variants
  in
  let* _ = optional_enum params "sandbox" sandbox_mode_variants in
  let* _ = optional_string params "permissions" in
  let* () =
    match J.find "config" params with
    | None | Some J.Null | Some (J.Object _) -> Ok ()
    | Some _ -> Error (type_error "config" "a map")
  in
  let* _ = optional_string params "baseInstructions" in
  let* _ = optional_string params "developerInstructions" in
  let* _ = defaulted_bool params "ephemeral" in
  let* _ = defaulted_bool params "attachToSource" in
  let* _ = optional_string params "threadSource" in
  let* _ = defaulted_bool params "excludeTurns" in
  ignore_result (defaulted_bool params "deferGoalContinuation")

(* archive/unarchive/unsubscribe/elicitation: required
   threadId only.  Delete adds savedSideChatIds. *)
let thread_id_only_of_params params =
  ignore_result (required_string params "threadId")

let delete_of_params params =
  let* _ = required_string params "threadId" in
  ignore_result (optional_string_array params "savedSideChatIds")

(* thread/metadata/update (ThreadMetadataUpdateParams +
   ThreadMetadataGitInfoUpdateParams double-option fields). *)
let metadata_update_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = optional_string params "projectId" in
  let* () =
    match J.find "gitInfo" params with
    | None | Some J.Null -> Ok ()
    | Some (J.Object _ as git_info) ->
        let* _ = double_option_string git_info "sha" in
        let* _ = double_option_string git_info "branch" in
        ignore_result (double_option_string git_info "originUrl")
    | Some _ -> Error (type_error "gitInfo" "struct ThreadMetadataGitInfoUpdateParams")
  in
  ignore_result (optional_bool params "daybreakEnabled")

(* thread/section/move: sectionId is required-but-nullable
   (Option::deserialize), beforeThreadId optional. *)
let section_move_of_params params =
  let* _ = required_string params "threadId" in
  let* () =
    match J.find "sectionId" params with
    | None -> Error "missing field `sectionId`"
    | Some J.Null | Some (J.String _) -> Ok ()
    | Some _ -> Error (type_error "sectionId" "a string")
  in
  ignore_result (optional_string params "beforeThreadId")

(* TurnEnvironmentParams entries in settings/update. *)
let environments_error = function
  | J.Array items ->
      let rec go = function
        | [] -> Ok ()
        | J.Object _ as item :: rest ->
            let* _ = required_string item "environmentId" in
            let* _ = required_string item "cwd" in
            let* _ = optional_string_array item "runtimeWorkspaceRoots" in
            go rest
        | _ :: _ -> Error (type_error "environments" "TurnEnvironmentParams")
      in
      go items
  | _ -> Error (type_error "environments" "a sequence")

(* CollaborationMode {mode, settings{model,
   reasoning_effort?, developer_instructions?}}; mode kinds
   plan/default with legacy aliases. *)
let collaboration_mode_error = function
  | J.Object fields -> (
      let* () =
        match List.assoc_opt "mode" fields with
        | Some
            (J.String
              ("plan" | "default" | "code" | "pair_programming"
              | "execute" | "custom")) ->
            Ok ()
        | Some (J.String other) ->
            Error (Printf.sprintf "unknown variant `%s` for `mode`" other)
        | Some _ -> Error (type_error "mode" "a string")
        | None -> Error "missing field `mode`"
      in
      match List.assoc_opt "settings" fields with
      | Some (J.Object _ as settings) ->
          let* _ = required_string settings "model" in
          let* _ = optional_string settings "reasoning_effort" in
          ignore_result (optional_string settings "developer_instructions")
      | Some _ -> Error (type_error "settings" "struct Settings")
      | None -> Error "missing field `settings`")
  | _ -> Error (type_error "collaborationMode" "struct CollaborationMode")

(* MultiAgentMode wire: "none" | "explicitRequestOnly" |
   "proactive" | {"custom": string}. *)
let multi_agent_mode_error = function
  | J.String ("none" | "explicitRequestOnly" | "proactive") -> Ok ()
  | J.String other ->
      Error (Printf.sprintf "unknown variant `%s` for `multiAgentMode`" other)
  | J.Object [ ("custom", J.String _) ] -> Ok ()
  | _ -> Error (type_error "multiAgentMode" "MultiAgentMode")

(* thread/settings/update (ThreadSettingsUpdateParams).
   ReasoningEffort is a non-empty string (custom values are
   model-defined), summary/personality are closed enums. *)
let settings_update_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = optional_string_array params "disabledPluginIds" in
  let* _ = optional_string params "cwd" in
  let* () =
    match J.find "environments" params with
    | None | Some J.Null -> Ok ()
    | Some value -> environments_error value
  in
  let* () = optional_approval_policy params "approvalPolicy" in
  let* _ =
    optional_enum params "approvalsReviewer" approvals_reviewer_variants
  in
  let* () = optional_sandbox_policy params "sandboxPolicy" in
  let* _ = optional_string params "permissions" in
  let* _ = optional_string params "model" in
  let* _ = double_option_string params "serviceTier" in
  let* () =
    match optional_string params "effort" with
    | Ok (Some "") -> Error (type_error "effort" "a non-empty string")
    | Ok _ -> Ok ()
    | Error message -> Error message
  in
  let* _ =
    optional_enum params "summary" [ "auto"; "concise"; "detailed"; "none" ]
  in
  let* () =
    match J.find "collaborationMode" params with
    | None | Some J.Null -> Ok ()
    | Some value -> collaboration_mode_error value
  in
  let* () =
    match J.find "multiAgentMode" params with
    | None | Some J.Null -> Ok ()
    | Some value -> multi_agent_mode_error value
  in
  ignore_result
    (optional_enum params "personality" [ "none"; "friendly"; "pragmatic" ])

let source_kind_variants =
  [
    "cli"; "vscode"; "exec"; "appServer"; "subAgent";
    "subAgentReview"; "subAgentCompact"; "subAgentThreadSpawn";
    "subAgentOther"; "unknown";
  ]

(* thread/list (ThreadListParams).  Returns the double-option
   section/project selectors so the arm can apply the null
   (unsectioned/unassigned only) filters. *)
let list_of_params params =
  let* _ = defaulted_bool params "includeAttachedThreads" in
  let* _ = defaulted_bool params "currentAccountOnly" in
  let* _ = optional_string params "cursor" in
  let* _ = optional_u32 params "limit" in
  let* _ = optional_string_array params "includedThreadIds" in
  let* _ = optional_string_array params "excludedThreadIds" in
  let* _ =
    optional_enum params "sortKey"
      [ "created_at"; "updated_at"; "recency_at"; "section_position" ]
  in
  let* _ = optional_enum params "sortDirection" [ "asc"; "desc" ] in
  let* _ = optional_string_array params "modelProviders" in
  let* _ = optional_enum_array params "sourceKinds" source_kind_variants in
  let* _ = optional_string_array params "originators" in
  let* _ = optional_bool params "archived" in
  let* section_id = double_option_string params "sectionId" in
  let* project_id = double_option_string params "projectId" in
  let* () =
    match J.find "cwd" params with
    | None | Some J.Null | Some (J.String _) -> Ok ()
    | Some (J.Array items) ->
        if List.for_all (function J.String _ -> true | _ -> false) items
        then Ok ()
        else Error (type_error "cwd" "a string")
    | Some _ -> Error (type_error "cwd" "a string or sequence")
  in
  let* _ = defaulted_bool params "useStateDbOnly" in
  let* _ = optional_string params "searchTerm" in
  let* _ = optional_string params "parentThreadId" in
  let* _ = optional_string params "ancestorThreadId" in
  let* _ = optional_string params "attachedToThreadId" in
  Ok (section_id, project_id)

(* thread/read (ThreadReadParams). *)
let read_of_params params =
  let* _ = required_string params "threadId" in
  ignore_result (defaulted_bool params "includeTurns")

(* thread/readState/update: operation is a tagged
   read|unread object and expectedRevision is required. *)
let read_state_update_of_params params =
  let* _ = required_string params "threadId" in
  let* () =
    match J.find "operation" params with
    | None -> Error "missing field `operation`"
    | Some (J.Object fields) -> (
        match List.assoc_opt "type" fields with
        | Some (J.String ("read" | "unread")) -> Ok ()
        | Some (J.String other) ->
            Error
              (Printf.sprintf "unknown variant `%s` for `operation`" other)
        | _ -> Error (type_error "operation" "ThreadReadStateOperation"))
    | Some _ -> Error (type_error "operation" "ThreadReadStateOperation")
  in
  ignore_result (required_string params "expectedRevision")

(* thread/turns/list (ThreadTurnsListParams). *)
let turns_list_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = defaulted_bool params "deferImages" in
  let* _ = optional_string params "cursor" in
  let* _ = optional_u32 params "limit" in
  let* _ = optional_enum params "sortDirection" [ "asc"; "desc" ] in
  ignore_result
    (optional_enum params "itemsView" [ "notLoaded"; "summary"; "full" ])

(* thread/items/list (ThreadItemsListParams): cursor is an
   opaque string or a tagged item anchor; deferOutput holds
   defaulted bools. *)
let items_list_of_params params =
  let* _ = required_string params "threadId" in
  let* _ = defaulted_bool params "deferImages" in
  let* _ = optional_string params "turnId" in
  let* () =
    match J.find "cursor" params with
    | None | Some J.Null | Some (J.String _) -> Ok ()
    | Some (J.Object fields) -> (
        match List.assoc_opt "type" fields with
        | Some (J.String "item") -> (
            match List.assoc_opt "itemId" fields with
            | Some (J.String _) -> Ok ()
            | Some _ -> Error (type_error "itemId" "a string")
            | None -> Error "missing field `itemId`")
        | Some (J.String other) ->
            Error (Printf.sprintf "unknown variant `%s` for `cursor`" other)
        | _ -> Error (type_error "cursor" "ThreadItemsListCursor"))
    | Some _ -> Error (type_error "cursor" "ThreadItemsListCursor")
  in
  let* _ = optional_u32 params "limit" in
  let* _ = optional_enum params "sortDirection" [ "asc"; "desc" ] in
  match J.find "deferOutput" params with
  | None | Some J.Null -> Ok ()
  | Some (J.Object _ as defer_output) ->
      let* _ = defaulted_bool defer_output "commandExecution" in
      ignore_result (defaulted_bool defer_output "mcpToolCall")
  | Some _ -> Error (type_error "deferOutput" "struct ThreadItemOutputDeferral")

(* thread/memoryMode/set + thread/memory/read. *)
let memory_mode_set_of_params params =
  let* _ = required_string params "threadId" in
  ignore_result (required_enum params "mode" [ "enabled"; "disabled" ])
