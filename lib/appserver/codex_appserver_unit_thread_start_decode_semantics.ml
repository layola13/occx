(* Unit-test transcription round 4 (appserver line): thread/start
   params decode, semantic 1:1 from upstream
   app-server-protocol/src/protocol/v2/thread.rs
   (ThreadStartParams / ThreadStartSource), v2/shared.rs
   (SandboxMode kebab-case, AskForApproval, ApprovalsReviewer),
   v2/thread_data.rs (ThreadHistoryMode lowercase, ThreadSource
   try-from-string), protocol/src/config_types.rs (Personality,
   MultiAgentMode wire) and protocol/src/capabilities.rs
   (SelectedCapabilityRoot / CapabilityRootLocation).

   Lion four-class: pure semantic = serde decode of
   ThreadStartParams (optional-nullable vs serde-default bool
   vs double-option serviceTier, closed enums, string arrays,
   environments entries, capability roots); mock IO =
   in-process session probes in codex_selftest.ml (malformed
   thread/start must create no thread and emit no
   thread/started); blocked = live model/MCP execution behind
   a valid thread/start and the 14 native census arms
   (13 windows / 1 macOS, cfg re-audited this round, none
   fake-converted); implementation detail = serde error
   positions and the dynamic-tool normalize internals (the
   existing dynamic_tools_error validator stays behind the
   array-shape decision here).

   Frozen first: the type-level probes all passed pre-fix --
   the generic typed decoder (codex_params
   decode_client_params over the params table) already
   rejects wrong-typed/unknown-variant approvalPolicy /
   sandbox / ephemeral / cwd / environments etc. before
   handle_thread_start, so those semantics are pinned, not
   re-wired.  The true gaps the transcription exposed are
   the value-level arms the generic decoder cannot see:
   runtimeWorkspaceRoots relative paths were accepted and
   stored verbatim (upstream native_runtime_workspace_roots
   rejects "invalid runtimeWorkspaceRoots: path is not
   absolute: {path}" in thread_processor.rs),
   selectedCapabilityRoots location.path relative paths were
   accepted (upstream deserialize_path_uri_from_api_path
   rejects "path `{path}` is not absolute" at decode), and
   multiAgentMode "none" was false-rejected as an unknown
   variant (upstream MultiAgentModeWire::None maps to
   Custom("")).

   Decisions transcribed here (reusing the round-81 settings
   validators for approvalPolicy / environments /
   multiAgentMode); the roots/capability gate is wired
   fail-closed in codex_server.ml before the
   sandbox/permissions conflict check, project lookup,
   implicit-trust persistence or thread creation, and the
   "none" alias in codex_params.ml decode_enum beside the
   SandboxPolicy post-check.  config values
   (HashMap<String, JsonValue>) and dynamicTools entries
   (normalize_dynamic_tool_specs) stay behind these
   decisions; experimental-field gating is unchanged.
   ococ overlap: none (no app-server thread surface);
   registered only. *)

module J = Codex_json
module W =
  Codex_appserver_thread_lifecycle_list_settings_production_wiring_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/shared.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread_data.rs", 0);
    ("protocol/src/config_types.rs", 0);
    ("protocol/src/capabilities.rs", 0);
    ("app-server/src/request_processors/thread_processor.rs", 0);
  ]

let ( let* ) = Result.bind
let ignore_result result = Result.map (fun _ -> ()) result

(* Option<HashMap<String, JsonValue>>: absent/null is None, a
   non-object rejects instead of reading as no overrides. *)
let optional_config params =
  match J.find "config" params with
  | None | Some J.Null | Some (J.Object _) -> Ok ()
  | Some _ -> Error (W.type_error "config" "a map")

(* dynamicTools: Option<Vec<JsonValue>> at decode (entries are
   normalized by deserialize_dynamic_tool_specs, validated by
   the existing production validator behind this decision); a
   non-array rejects instead of reading as no dynamic tools. *)
let optional_dynamic_tools params =
  match J.find "dynamicTools" params with
  | None | Some J.Null | Some (J.Array _) -> Ok ()
  | Some _ -> Error (W.type_error "dynamicTools" "a sequence")

(* SelectedCapabilityRoot {id, location}: location is the
   internally-tagged CapabilityRootLocation, sole variant
   {type:"environment", environmentId, path}; a malformed root
   rejects instead of being dropped from the selection. *)
let capability_root_error = function
  | J.Object _ as root -> (
      let* _ = W.required_string root "id" in
      match J.find "location" root with
      | Some (J.Object _ as location) -> (
          match J.find "type" location with
          | Some (J.String "environment") ->
              let* _ = W.required_string location "environmentId" in
              ignore_result (W.required_string location "path")
          | Some (J.String other) ->
              Error
                (Printf.sprintf "unknown variant `%s` for `type`"
                   other)
          | Some _ -> Error (W.type_error "type" "a string")
          | None -> Error "missing field `type`")
      | Some _ ->
          Error
            (W.type_error "location" "enum CapabilityRootLocation")
      | None -> Error "missing field `location`")
  | _ ->
      Error
        (W.type_error "selectedCapabilityRoots"
           "struct SelectedCapabilityRoot")

let optional_capability_roots params =
  match J.find "selectedCapabilityRoots" params with
  | None | Some J.Null -> Ok ()
  | Some (J.Array items) ->
      let rec go = function
        | [] -> Ok ()
        | item :: rest ->
            let* () = capability_root_error item in
            go rest
      in
      go items
  | Some _ ->
      Error (W.type_error "selectedCapabilityRoots" "a sequence")

(* ThreadStartParams decode over the params object.  Field
   order mirrors the struct declaration so the first decode
   error matches upstream's.  threadSource is try-from-string:
   any string parses (unknown values are Feature), only a
   non-string rejects. *)
let thread_start_of_params params =
  let* _ = W.optional_bool params "useSearchMcp" in
  let* _ = W.optional_string params "model" in
  let* _ = W.optional_string params "modelProvider" in
  let* _ = W.defaulted_bool params "allowProviderModelFallback" in
  let* _ = W.double_option_string params "serviceTier" in
  let* _ = W.optional_string params "cwd" in
  let* _ = W.defaulted_bool params "disableImplicitProjectTrust" in
  let* _ = W.optional_string_array params "runtimeWorkspaceRoots" in
  let* () = W.optional_approval_policy params "approvalPolicy" in
  let* _ =
    W.optional_enum params "approvalsReviewer"
      W.approvals_reviewer_variants
  in
  let* _ =
    W.optional_enum params "sandbox" W.sandbox_mode_variants
  in
  let* _ = W.optional_string params "permissions" in
  let* () = optional_config params in
  let* _ = W.optional_string params "serviceName" in
  let* _ = W.optional_string params "baseInstructions" in
  let* _ = W.optional_string params "developerInstructions" in
  let* _ =
    W.optional_enum params "personality"
      [ "none"; "friendly"; "pragmatic" ]
  in
  let* () =
    match J.find "multiAgentMode" params with
    | None | Some J.Null -> Ok ()
    | Some value -> W.multi_agent_mode_error value
  in
  let* _ = W.optional_bool params "ephemeral" in
  let* _ =
    W.optional_enum params "historyMode" [ "legacy"; "paginated" ]
  in
  let* _ =
    W.optional_enum params "sessionStartSource"
      [ "startup"; "clear" ]
  in
  let* _ = W.optional_string params "threadSource" in
  let* _ = W.optional_string params "projectId" in
  let* _ = W.optional_bool params "daybreakEnabled" in
  let* _ =
    W.optional_bool params "daybreakProgramPropagationEnrolled"
  in
  let* () =
    match J.find "environments" params with
    | None | Some J.Null -> Ok ()
    | Some value -> W.environments_error value
  in
  let* _ = W.defaulted_bool params "isolatedDynamicTools" in
  let* () = optional_dynamic_tools params in
  let* () = optional_capability_roots params in
  let* _ = W.optional_string params "mockExperimentalField" in
  ignore_result (W.defaulted_bool params "experimentalRawEvents")

(* Raw params value: every ThreadStartParams field is optional
   or defaulted, so absent params decode as {}; a non-object
   (including null) is the serde struct error, never {}. *)
let thread_start_of_raw = function
  | None -> Ok ()
  | Some (J.Object _ as params) -> thread_start_of_params params
  | Some _ -> Error (W.type_error "params" "an object")

(* Absolute-path syntax for a capability-root location path:
   PathUri::parse accepts file:// URIs, otherwise
   infer_absolute_path_convention accepts absolute POSIX,
   Windows drive and UNC spellings; anything else is the
   serde error "path `{path}` is not absolute". *)
let capability_path_absolute path =
  let len = String.length path in
  (len > 0 && path.[0] = '/')
  || (len >= 7 && String.sub path 0 7 = "file://")
  || (len >= 3
      && ((path.[0] >= 'A' && path.[0] <= 'Z')
         || (path.[0] >= 'a' && path.[0] <= 'z'))
      && path.[1] = ':'
      && (path.[2] = '\\' || path.[2] = '/'))
  || (len >= 2 && path.[0] = '\\' && path.[1] = '\\')

(* Production gate over raw thread/start params, returning the
   full upstream error message: native_runtime_workspace_roots
   host-absolute check (processor invalid_request, no prefix)
   and the capability-root path decode error (Invalid request
   prefix).  Type-level malformation is already rejected by
   the generic typed decoder before dispatch. *)
let start_gate_error params =
  let raw = match params with Some json -> json | None -> J.Object [] in
  let roots_error =
    match J.find "runtimeWorkspaceRoots" raw with
    | Some (J.Array roots) ->
        List.find_map
          (function
            | J.String root
              when not (String.length root > 0 && root.[0] = '/') ->
                Some
                  (Printf.sprintf
                     "invalid runtimeWorkspaceRoots: path is not \
                      absolute: %s"
                     root)
            | _ -> None)
          roots
    | _ -> None
  in
  match roots_error with
  | Some _ as error -> error
  | None -> (
      match J.find "selectedCapabilityRoots" raw with
      | Some (J.Array roots) ->
          List.find_map
            (fun root ->
              match J.find "location" root with
              | Some location -> (
                  match J.string_field "path" location with
                  | Some path when not (capability_path_absolute path)
                    ->
                      Some
                        (Printf.sprintf
                           "Invalid request: path `%s` is not \
                            absolute"
                           path)
                  | _ -> None)
              | None -> None)
            roots
      | _ -> None)
