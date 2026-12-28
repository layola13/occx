(* Semantic round 21b (T8 appserver): COVERAGE long tail item by
   item -- turn_processor inner bodies (turn/start tool-output and
   input-limit guards, thread settings overrides, steer/interrupt
   not-submitted mapping, review target, realtime arms), the
   config_processor remainder (read/feature-enablement/reload
   scopes, requirements-to-API mapping decisions), the
   thread_processor read remainder (items list/read/image/timeline/
   metadata/occurrences, defer-images gating, store error mapping),
   the differential-loop scan registry extension (registration
   only), and precision corners.
   Every item is an executable pure fold / decision function / ordered
   plan: nothing spawns a process or thread, opens a socket, dials
   remote/cloud, reads a secret file, or runs a login/dialogue flow
   (12h hard rule to 2026-12-24 07:36 CST); live execution and
   differential execution stay deferred past the hard rule.  All 1:1
   first, masking later (user rule): upstream embedded constants /
   endpoints / env names in scope are copied verbatim into code
   below; no credential value exists in this surface, so none is
   registered.

   Upstream (openai/codex 52baeae):
   - Turn        app-server/src/request_processors/
                   turn_processor.rs
   - Config      app-server/src/request_processors/
                   config_processor.rs
   - Thread_read app-server/src/request_processors/
                   thread_processor.rs (items/timeline/metadata/
                   occurrences/read-view remainder)
   - Differential_scan  scan registry extension mirrored in
                   COVERAGE.md; registration only, no comparison
                   executed
   - Precision   constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_appserver_thread_daemon_remote string helpers; Codex_appserver_live_in_process Live /
   Thread_resume wordings shared with this round.  ococ has no
   turn/config/thread-read processors, so those bodies are new
   writes over the reused wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote
module A = Codex_appserver_live_in_process

let trim = H.trim
let starts_with = H.starts_with
let ends_with = H.ends_with
let contains_sub = H.contains_sub
let clamp = H.clamp
let dedupe_preserve = H.dedupe_preserve
let split_on_char = String.split_on_char
let lowercase = String.lowercase_ascii
let opt_or fallback = function None -> fallback | Some x -> x

let wire_string s = J.String (lowercase s)

(* ---------------------------------------------------------------- *)
(* Turn: turn_processor.rs inner bodies.                           *)
(* ---------------------------------------------------------------- *)

module Turn = struct
  (* MAX_USER_INPUT_TEXT_CHARS = 1 << 20 (protocol user_input.rs). *)
  let max_user_input_text_chars = 1 lsl 20

  (* validate_response_item_image_urls: the first invalid item is
     named by index. *)
  let response_item_invalid_error ~index ~error =
    Printf.sprintf "items[%d] is not a valid response item: %s" index error

  let first_invalid_response_item items =
    let rec go index = function
      | [] -> None
      | Some error :: _ -> Some (response_item_invalid_error ~index ~error)
      | None :: rest -> go (index + 1) rest
    in
    go 0 items

  (* Entry arms and their inner bodies, in declaration order. *)
  let entry_arms =
    [ "turn_start"; "thread_guardian_review"; "thread_inject_items";
      "thread_prepare_approved_plan"; "thread_settings_update";
      "thread_environment_attach"; "turn_settings_update"; "turn_steer";
      "turn_interrupt"; "thread_realtime_start";
      "thread_realtime_append_audio"; "thread_realtime_append_text";
      "thread_realtime_append_speech"; "thread_realtime_stop";
      "thread_realtime_list_voices"; "review_start" ]

  (* Guardian review: V3 recorded review rejects rootEvidence;
     other failures are internal_error "Guardian review failed". *)
  let guardian_review_error ~kind ~message =
    match kind with
    | "v3_root_evidence" ->
        R.invalid_request "Guardian V3 recorded review does not support rootEvidence"
    | _ -> R.internal_error (Printf.sprintf "Guardian review failed: %s" message)

  (* Prepare-approved-plan: attachmentPath must be absolute, and
     that failure is invalid_params; preparation failure is
     internal_error. *)
  let attachment_path_error =
    R.invalid_params "`attachmentPath` must be absolute on the app server"

  let prepare_plan_error err =
    R.internal_error (Printf.sprintf "failed to prepare the approved plan: %s" err)

  let attachment_path_guard ~is_absolute =
    if is_absolute then Ok () else Error attachment_path_error

  (* Environment attach: a missing resolved environment and an
     attach failure are both internal_error with distinct wording. *)
  let missing_environment_error =
    R.internal_error "missing resolved environment for attach"

  let attach_environment_error err =
    R.internal_error (Printf.sprintf "failed to attach environment: %s" err)

  (* Turn settings update: submit failure vs operation-ended-before-
     replying are distinct internal errors. *)
  let turn_settings_submit_error err =
    R.internal_error (Printf.sprintf "failed to submit turn settings: %s" err)

  let turn_settings_ended_error =
    R.internal_error "turn settings operation ended before replying"

  (* Review start failure is internal_error. *)
  let review_start_error err =
    R.internal_error (Printf.sprintf "failed to start review: %s" err)

  (* load_thread: unparseable id is invalid_request "invalid thread
     id: {err}"; a missing thread is invalid_request "thread not
     found: {id}" (the core error is discarded). *)
  let load_thread_error ~parse_error ~thread_id =
    match parse_error with
    | Some err -> A.Thread_resume.invalid_thread_id_error err
    | None ->
        R.invalid_request (Printf.sprintf "thread not found: %s" thread_id)

  (* thread_workspace_kind: assigned -> "project", unassigned ->
     "projectless", unknown -> None; only codex-tui turns infer the
     workspace kind from it. *)
  let workspace_kind = function
    | Some true -> Some "project"
    | Some false -> Some "projectless"
    | None -> None

  let infer_workspace_kind ~client_name =
    client_name = Some "codex-tui"

  (* Review target validation: branch/sha/instructions must not be
     empty, each invalid_request with its own wording. *)
  let review_target_error ~kind ~value =
    if trim value <> "" then None
    else
      Some
        (R.invalid_request
           (match kind with
            | "branch" -> "branch must not be empty"
            | "sha" -> "sha must not be empty"
            | _ -> "instructions must not be empty"))

  (* Input-too-large error: message carries both numbers, data
     carries input_error_code/max_chars/actual_chars, and the
     analytics class is Input(TooLarge). *)
  let input_too_large_error actual_chars =
    { R.code = R.invalid_request_error_code;
      message =
        Printf.sprintf "Input exceeds the maximum length of %d characters."
          max_user_input_text_chars;
      data =
        Some
          (J.obj
             [ ("input_error_code", J.str R.input_too_large_error_code);
               ("max_chars", J.int max_user_input_text_chars);
               ("actual_chars", J.int actual_chars) ]) }

  let input_limit_guard actual_chars =
    if actual_chars > max_user_input_text_chars then
      Error (input_too_large_error actual_chars)
    else Ok ()

  (* turn_start_inner guard order: requirements, toolOutput guards,
     input limit, additional-context mapping, workspace-kind
     inference, environment requests, cwd resolution, environment
     override, thread settings, submission. *)
  let turn_start_plan =
    [ "load_thread_and_requirements"; "tool_output_guards"; "input_limit";
      "map_additional_context"; "infer_workspace_kind_codex_tui_only";
      "runtime_workspace_roots"; "environment_requests";
      "build_input_or_tool_output"; "resolve_request_cwd";
      "build_environment_override"; "build_thread_settings_overrides";
      "submit_turn_input"; "map_submission"; "record_turn_recency";
      "build_turn_response" ]

  (* toolOutput guards in order: cannot combine with nonempty
     input; name must not be empty; delegation/automation output
     must be a string. *)
  let tool_output_guard ~input_nonempty ~name_empty ~kind ~output_is_text =
    if input_nonempty then
      Error
        (R.invalid_request "`toolOutput` cannot be combined with nonempty `input`")
    else if name_empty then
      Error (R.invalid_request "`toolOutput.name` must not be empty")
    else if (kind = Some "delegation" || kind = Some "automation")
            && not output_is_text
    then
      Error
        (R.invalid_request
           "`toolOutput.output` must be a string when `toolOutput.kind` is \
            `delegation` or `automation`")
    else Ok ()

  (* Character accounting counts input text plus tool-output text;
     exactly MAX is allowed, MAX+1 is not. *)
  let actual_input_chars ~input_chars ~tool_output_chars =
    input_chars + tool_output_chars

  (* A retained or kinded tool output becomes a function-call-output
     response item; a plain one is submitted as input. *)
  let tool_output_submission ~retain ~kind_present =
    if retain || kind_present then "function_call_output_item" else "input"

  (* Submission mapping: InvalidRequest details pass through; other
     core errors are internal_error "failed to submit turn input";
     an agent-acceptance submission where a turn was expected is
     internal_error "user input unexpectedly returned agent
     acceptance"; NotSubmitted reasons map by kind, with
     ServerDraining using the shared draining error. *)
  let turn_submit_core_error ~details_kind ~message =
    match details_kind with
    | "invalid_request" -> R.invalid_request message
    | _ ->
        R.internal_error (Printf.sprintf "failed to submit turn input: %s" message)

  let agent_acceptance_error =
    R.internal_error "user input unexpectedly returned agent acceptance"

  let not_submitted_error reason =
    match reason with
    | "server_draining" -> R.server_draining_error ()
    | other ->
        R.internal_error (Printf.sprintf "failed to submit turn input: %s" other)

  (* Recency is recorded only when the turn both had input and
     started. *)
  let record_recency ~turn_has_input ~started = turn_has_input && started

  (* build_thread_settings_overrides guards: permissions cannot
     combine with sandboxPolicy; writableRoots needs exactly one
     selected environment and must stay within the selected
     workspace roots; an invalid sandboxPolicy names the decode
     error; a missing thread snapshot names the method; provider
     requirements changing mid-turn asks for a retry; a disallowed
     configured permission_profile and invalid overrides have
     distinct wordings. *)
  let settings_permissions_conflict =
    R.invalid_request "`permissions` cannot be combined with `sandboxPolicy`"

  let writable_roots_environment_error =
    R.invalid_request "sandboxPolicy.writableRoots requires one selected environment"

  let writable_roots_exceeds_error =
    R.invalid_request "sandboxPolicy.writableRoots exceeds the selected workspace roots"

  let invalid_sandbox_policy_error err =
    R.invalid_request (Printf.sprintf "invalid sandboxPolicy: %s" err)

  let permission_snapshot_missing_error method_name =
    R.internal_error
      (Printf.sprintf "%s permission selection missing thread snapshot" method_name)

  let provider_requirements_changed_error =
    R.invalid_request "provider requirements changed during turn/start, please retry"

  let permission_profile_disallowed_error =
    R.invalid_request "Configured value for `permission_profile` is disallowed"

  let invalid_settings_override_warning warning =
    R.invalid_request (Printf.sprintf "invalid thread settings override: %s" warning)

  let invalid_settings_override_error err =
    R.invalid_request (Printf.sprintf "invalid thread settings override: %s" err)

  let settings_override_guard_order =
    [ "permissions_sandbox_policy_conflict"; "writable_roots_environment_count";
      "writable_roots_within_workspace"; "sandbox_policy_decode";
      "permission_snapshot_present"; "provider_requirements_stable";
      "permission_profile_allowed"; "override_warnings" ]

  (* thread_settings_update_inner: the operation name in errors is
     thread/settings/update; submit failure and ended-before-reply
     mirror turn settings. *)
  let thread_settings_method = "thread/settings/update"

  let thread_settings_submit_error err =
    R.internal_error (Printf.sprintf "failed to update thread settings: %s" err)

  let thread_settings_ended_error =
    R.internal_error "thread settings operation ended before replying"

  (* Inject items failure and client-info failure wordings. *)
  let inject_items_error err =
    R.internal_error (Printf.sprintf "failed to inject response items: %s" err)

  let set_client_info_error err =
    R.internal_error (Printf.sprintf "failed to set app server client info: %s" err)

  (* turn_steer_inner guard order: load thread, expectedTurnId
     non-empty, input limit, map items/context, submit. *)
  let turn_steer_plan =
    [ "load_thread"; "expected_turn_id_nonempty"; "input_limit";
      "map_input_items"; "map_additional_context"; "submit_steer";
      "map_not_submitted"; "record_steer_recency_async" ]

  let expected_turn_id_empty_error =
    R.invalid_request "expectedTurnId must not be empty"

  let steer_core_error ~details_kind ~message =
    match details_kind with
    | "invalid_request" -> R.invalid_request message
    | _ -> R.internal_error (Printf.sprintf "failed to steer turn: %s" message)

  (* Steer NotSubmitted mapping: ServerDraining is the shared
     draining error; NoActiveTurn/NotIdle/Superseded share "no
     active turn to steer"; ExpectedTurnMismatch names both ids;
     review/compact turns are not steerable and carry a TurnError
     data payload (serialization failure has its own wording);
     EmptyInput and output-schema mismatch have theirs.  All but
     draining are invalid_request. *)
  type steer_not_submitted =
    | Steer_draining
    | Steer_no_active
    | Steer_mismatch of string * string
    | Steer_review
    | Steer_compact
    | Steer_empty_input
    | Steer_schema_mismatch

  let steer_not_submitted_error = function
    | Steer_draining -> R.server_draining_error ()
    | Steer_no_active -> R.invalid_request "no active turn to steer"
    | Steer_mismatch (expected, actual) ->
        R.invalid_request
          (Printf.sprintf "expected active turn id `%s` but found `%s`"
             expected actual)
    | Steer_review -> R.invalid_request "cannot steer a review turn"
    | Steer_compact -> R.invalid_request "cannot steer a compact turn"
    | Steer_empty_input -> R.invalid_request "input must not be empty"
    | Steer_schema_mismatch ->
        R.invalid_request "active turn uses a different output schema"

  let steer_analytics_class = function
    | Steer_draining -> "server_draining"
    | Steer_no_active -> "turn_steer_no_active_turn"
    | Steer_mismatch _ -> "turn_steer_expected_turn_mismatch"
    | Steer_review -> "turn_steer_non_steerable_review"
    | Steer_compact -> "turn_steer_non_steerable_compact"
    | Steer_empty_input -> "input_empty"
    | Steer_schema_mismatch -> "turn_steer_schema_mismatch"

  let steer_error_serialize_warning =
    "failed to serialize active-turn-not-steerable turn error"

  (* Steer recency: allocated from the thread state db, applied
     under a writer permit on a spawned task; a failed touch
     upgrades the weak thread ref and retries; failures only warn
     "failed to record steer recency" and never fail the steer. *)
  let steer_recency_plan =
    [ "allocate_recency_at_now"; "acquire_writer_permit"; "apply_touch";
      "on_miss_upgrade_weak_thread_and_retry"; "warn_on_failure_only" ]

  let steer_recency_warning = "failed to record steer recency"

  (* Realtime prepare: option keys includeStartupContext /
     initialItems / delegationAckFiller; an existing-call transport
     rejects unsupported options by name. *)
  let realtime_option_keys =
    [ "includeStartupContext"; "initialItems"; "delegationAckFiller" ]

  let realtime_unsupported_option_error option =
    R.invalid_request
      (Printf.sprintf "existingCall transport does not support %s" option)

  let realtime_errors =
    [ ("start", "failed to start realtime conversation: {err}");
      ("append_audio", "failed to append realtime conversation audio: {err}");
      ("append_text", "failed to append realtime conversation text: {err}");
      ("append_speech", "failed to append realtime conversation speech: {err}");
      ("stop", "failed to stop realtime conversation: {err}") ]

  let realtime_error ~arm ~error =
    let template =
      opt_or "failed to start realtime conversation: {err}"
        (List.assoc_opt arm realtime_errors)
    in
    R.internal_error
      (String.concat error (split_on_char '{' template |> List.map (fun part ->
           if starts_with "err}" part then
             String.sub part 4 (String.length part - 4)
           else part)))

  (* build_review_turn registers the interrupt before the listener
     can consume the validated turn's terminal event. *)
  let review_turn_plan =
    [ "register_interrupt_first"; "build_turn"; "submit_review" ]

  (* turn_interrupt_inner: empty turn_id is an immediate empty
     success; a shut-down listener that no longer matches the
     thread is invalid_request; a mismatched listener active turn
     names both ids (no backticks, unlike steer); no active turn
     is invalid_request; submit failure removes the registration
     and is internal_error, unless the turn already terminated. *)
  let interrupt_empty_turn_ok turn_id = turn_id = ""

  let interrupt_mismatch_error ~expected ~actual =
    R.invalid_request
      (Printf.sprintf "expected active turn id %s but found %s" expected actual)

  let no_active_turn_interrupt_error =
    R.invalid_request "no active turn to interrupt"

  let interrupt_submit_error err =
    R.internal_error (Printf.sprintf "failed to interrupt turn: %s" err)

  let interrupt_startup_error err =
    R.internal_error (Printf.sprintf "failed to interrupt startup: %s" err)

  let interrupt_not_accepting_error =
    R.invalid_request "thread runtime is no longer accepting interrupts"

  (* Submit decision: interrupt is submitted when the core current
     turn is the terminal turn (or the agent is running), when a
     review delegate is awaited, or when the listener knows the
     terminal turn summary; otherwise no-active-turn.  A decision
     not to submit returns None (no response payload). *)
  let interrupt_submit_decision ~core_current_is_terminal ~agent_running
      ~awaiting_review_delegate ~listener_knows_terminal =
    core_current_is_terminal || agent_running || awaiting_review_delegate
    || listener_knows_terminal

  (* interrupt_terminal_turn_id: a forwarded turn id resolves to
     the last started outer turn only when its summary exists. *)
  let interrupt_terminal_turn_id ~forwarded ~last_started ~summary_exists
      ~turn_id =
    if forwarded = Some turn_id then
      match last_started with
      | Some outer when summary_exists outer -> Some outer
      | _ -> None
    else Some turn_id
end

(* ---------------------------------------------------------------- *)
(* Config: config_processor.rs remainder.                          *)
(* ---------------------------------------------------------------- *)

module Config = struct
  let background_migration_feature = "background_paginated_rollout_migration"

  (* SUPPORTED_EXPERIMENTAL_FEATURE_ENABLEMENT, declaration order
     (background migration sits fourth via the constant). *)
  let supported_experimental_features =
    [ "api_key_cyber_access_programs"; "api_key_model_discovery";
      "auth_elicitation"; background_migration_feature;
      "codex_apps_mcp_2026_07_28"; "daybreak_program_propagation";
      "mcp_2026_07_28"; "mcp_connection_sharing"; "mcp_lazy_stdio_startup";
      "mcp_shared_repl_cwd"; "memories"; "mentions_v2";
      "realtime_frames_local"; "remote_control"; "remote_plugin";
      "chatgpt_account_switching"; "tool_suggest"; "truncate_mcp_arguments";
      "windows_sandbox_service" ]

  (* config/read: on latest-config failure, layer read/decoding
     errors are reported first (config_manager.read) before the
     full-config validation error; supported features are then
     injected into config.additional.features, replacing a
     non-object features value with an empty object, skipping keys
     with no known feature. *)
  let config_read_plan =
    [ "load_latest_config"; "on_error_report_layer_errors_first";
      "config_read_response"; "inject_supported_feature_enablement" ]

  let features_injection ~existing_is_object =
    if existing_is_object then "insert_into_existing" else "replace_with_object"

  (* config_requirements_read always reports
     supports_independent_speed_modes = Some(true). *)
  let supports_independent_speed_modes = true

  (* batch_write session-defaults shortcut: a non-empty edit list
     touching only model / reasoning efforts / service tier /
     personality skips mutation handling and user reload entirely;
     otherwise mutation handling runs, then reload only when
     reload_user_config was requested. *)
  let session_default_keys =
    [ "model"; "model_reasoning_effort"; "plan_mode_reasoning_effort";
      "service_tier"; "personality" ]

  let session_defaults_only edits =
    edits <> [] && List.for_all (fun k -> List.mem k session_default_keys) edits

  let batch_write_plan ~edits ~reload_user_config =
    [ "batch_write_inner" ]
    @ (if session_defaults_only edits then []
       else
         [ "handle_config_mutation" ]
         @ (if reload_user_config then [ "reload_user_config" ] else []))

  (* value_write / batch_write_inner collect plugin-toggle
     candidates BEFORE the write and emit toggle events after it;
     unparseable plugin ids are skipped at emit time. *)
  let write_plan =
    [ "collect_plugin_enabled_candidates"; "write"; "emit_plugin_toggle_events" ]

  let plugin_toggle_event ~parse_ok ~enabled =
    if not parse_ok then None
    else Some (if enabled then "track_plugin_enabled" else "track_plugin_disabled")

  (* model_provider_config_write invalidates the catalog only for
     the written provider; default_set invalidates everything only
     on WriteStatus::Ok and runs boxed off the dispatcher stack. *)
  let provider_write_catalog_action = "invalidate_if_current_provider"
  let provider_default_catalog_action ~status_ok =
    if status_ok then "invalidate_all" else "none"

  let provider_capabilities_fields = [ "image_generation"; "web_search" ]

  (* handle_config_mutation clears plugin and skills caches;
     handle_config_mutation_result runs it only on success. *)
  let mutation_caches_cleared = [ "plugins_manager"; "skills_service" ]

  let mutation_result_plan ~ok =
    if ok then [ "handle_config_mutation"; "return_response" ]
    else [ "propagate_error" ]

  let load_latest_config_error err =
    R.internal_error
      (Printf.sprintf "failed to resolve feature override precedence: %s" err)

  (* set_experimental_feature_enablement: keys must be canonical
     AND supported; invalid keys are dropped with one joined
     warning; an empty remainder returns immediately; the saved-
     account policy is bound before config load so a slow request
     cannot enable a later login; non-project config validates
     before overrides are stored so a rejected write can retry. *)
  let feature_enablement_valid ~canonical ~key =
    canonical && List.mem key supported_experimental_features

  let invalid_feature_keys_warning keys =
    Printf.sprintf "ignoring invalid experimental feature enablement keys: %s"
      (String.concat ", " keys)

  let feature_enablement_plan =
    [ "retain_canonical_supported_keys"; "warn_invalid_keys_joined";
      "empty_returns_immediately"; "bind_saved_account_policy";
      "load_latest_config_validate"; "compute_background_migration_start";
      "extend_runtime_feature_enablement"; "apply_if_changed";
      "set_saved_account_policy_requested_and_enabled";
      "set_api_key_model_discovery"; "set_realtime_frames_local";
      "start_background_migration_if_newly_on"; "reload_scope_by_changed";
      "reload_config" ]

  let feature_enablement_update_error =
    R.internal_error "failed to update feature enablement"

  (* Background migration starts only when the request turns it on,
     it was off in the loaded config, and it is still on after
     applying enablement. *)
  let start_background_migration ~requested_on ~was_enabled ~now_enabled =
    requested_on && (not was_enabled) && now_enabled

  (* Saved-account policy ends enabled only when requested AND the
     feature is enabled in the applied config. *)
  let saved_account_policy_final ~requested ~feature_enabled =
    requested && feature_enabled

  type reload_scope = All | Unapplied

  let reload_scope_of_changed changed = if changed then All else Unapplied

  (* reload_config: the global queue serializes reloads; an
     incomplete prior reload forces scope All; All bumps the
     generation; completed is cleared before work and set only
     after guardian refresh, so an interrupted publication retries
     in full.  Local layers publish before guardian policy. *)
  let reload_config_plan =
    [ "lock_reload_state"; "force_all_if_incomplete";
      "bump_generation_if_all"; "mark_incomplete";
      "reload_thread_configs"; "refresh_guardian_policy";
      "mark_completed" ]

  let reload_scope_resolved ~completed ~scope =
    if completed then scope else All

  (* refresh_guardian_policy: a failed permit acquisition returns
     silently; Unapplied with nothing pending returns; pending is
     set before the refresh so cancellation and failure both leave
     the retry pending; success clears it, failure warns with the
     error kind. *)
  let guardian_refresh_decision ~permit_ok ~scope ~pending =
    if not permit_ok then "return_silent"
    else if scope = Unapplied && not pending then "return_nothing_pending"
    else "mark_pending_and_refresh"

  let guardian_refresh_warning = "failed to refresh Guardian policy"

  (* reload_thread_configs Unapplied fast path: if no live
     registered thread is behind the generation, return Unapplied
     untouched (a clean duplicate leaves pending EMA startups and
     sessions alone); a stale-but-unregistered thread does not
     force a retry. *)
  let unapplied_needs_retry threads =
    List.exists
      (fun (generation_current, registered_current) ->
        (not generation_current) && registered_current)
      threads

  (* Full reload: fence EMA startups before the publication
     snapshot; layer rebuild failure warns, disables MCP enterprise
     auth on every loaded thread, and returns All. *)
  let reload_layers_failure_plan =
    [ "revoke_mcp_ema_startups"; "load_config_layers";
      "on_error_warn"; "disable_mcp_enterprise_auth_all"; "return_all" ]

  let rebuild_layers_warning =
    "failed to rebuild user config for runtime refresh: {err}"

  (* Per-thread reload: up to 4 attempts; a thread already at the
     generation with no enterprise auth is skipped; load failure
     warns, disables enterprise auth, breaks; MCP promotion happens
     when mcp_servers/plugins/feature_requirements requirements
     changed (loaded MCP map and requirements stay under one
     owner); Published continues (promoted threads loop once more),
     Stale retries, Rejected warns and breaks. *)
  let reload_attempts_max = 4

  let thread_reload_skip ~generation_current ~enterprise_auth_present =
    generation_current && not enterprise_auth_present

  let promote_mcp ~mcp_changed ~plugins_changed ~features_changed =
    mcp_changed || plugins_changed || features_changed

  let reload_outcome_action ~outcome ~promote =
    match outcome with
    | "published" -> if promote then "loop_once_more" else "next_thread"
    | "stale" -> "retry_attempt"
    | "rejected" -> "warn_and_break"
    | _ -> "break"

  let reload_thread_warning = "failed to reload thread configuration"
  let reload_rejected_warning =
    "stopped user configuration reload after rejected refresh"
  let reload_changing_warning =
    "configuration kept changing during user reload; enterprise MCP disabled"

  (* Requirements-to-API mapping sections, in map_requirements_to_api
     order; each is a pure field projection with the corners below. *)
  let requirements_sections =
    [ "allowed_login_methods"; "computer_use"; "browser_use"; "hooks";
      "sandbox_mode"; "residency"; "network"; "permission_default";
      "allowlist"; "allow_appshots"; "allow_remote_control";
      "model_auto_review"; "new_thread_defaults";
      "allowed_windows_sandbox_implementations"; "exact_managed_values";
      "allow_managed_hooks_only" ]

  (* Allow/deny requirement is a closed two-variant enum mapped
     variant-for-variant; absent optional requirements stay None. *)
  let allow_deny_requirement = function
    | "allow" -> Some "allow"
    | "deny" -> Some "deny"
    | _ -> None

  (* Computer-use requirements fields; macos bundle_ids and windows
     aumids map entry-wise, windows exes keep publisher/product/
     binary names plus access. *)
  let computer_use_fields =
    [ "allow_locked_computer_use"; "allow_persistent_approval";
      "default_app_access"; "macos.bundle_ids"; "windows.aumids";
      "windows.exes" ]

  (* Browser-use requirements fields; extension request headers
     keep name/value pairs, origins map pattern-wise. *)
  let browser_use_fields =
    [ "extension.request_headers"; "allow_webmcp";
      "bypass_network_sandbox_policy"; "allow_history_access";
      "disable_auto_review"; "allow_global_persistent_approval";
      "default_origin_policy"; "origins" ]

  (* Browser origin policy fields; access/downloads/uploads/
     full_cdp_access/auto_review are allow-deny, persistent_approval
     is a plain bool, lifetime is Turn or Thread. *)
  let browser_origin_policy_fields =
    [ "access"; "downloads"; "uploads"; "full_cdp_access"; "auto_review";
      "persistent_approval"; "access_approval_lifetime" ]

  let browser_approval_lifetime = function
    | "turn" -> Some "turn"
    | "thread" -> Some "thread"
    | _ -> None

  (* Hook requirement events in mapping order; matcher groups keep
     matcher + handlers; handler kinds are Command/McpTool/Prompt/
     Agent; failure policy is Continue or Block. *)
  let hook_events =
    [ "pre_model_request"; "post_model_request"; "pre_tool_use";
      "permission_request"; "post_tool_use"; "pre_compact"; "post_compact";
      "session_start"; "session_end"; "user_prompt_submit";
      "subagent_start"; "subagent_stop"; "stop"; "interrupt" ]

  let hook_handler_kinds = [ "command"; "mcp_tool"; "prompt"; "agent" ]

  let hook_failure_policy = function
    | "continue" -> Some "continue"
    | "block" -> Some "block"
    | _ -> None

  (* Sandbox-mode requirement maps to the API SandboxMode or None;
     residency requirement likewise. *)
  let sandbox_mode_requirement = function
    | Some "read_only" -> Some "read-only"
    | Some "workspace_write" -> Some "workspace-write"
    | Some "danger_full_access" -> Some "danger-full-access"
    | Some "external_sandbox" -> None
    | _ -> None

  let residency_requirement = function
    | Some "us" -> Some "us"
    | _ -> None

  (* Network requirements: domain permissions and unix-socket
     permissions map entry-wise, preserving allow/deny. *)
  let network_permission_kinds = [ "domain"; "unix_socket" ]

  (* config_write_error carries the code name in data under
     config_write_error_code. *)
  let config_write_error ~code_name ~message =
    { R.code = R.invalid_params_error_code; message;
      data = Some (J.obj [ ("config_write_error_code", J.str code_name) ]) }
end

(* ---------------------------------------------------------------- *)
(* Thread_read: thread_processor read remainder.                   *)
(* ---------------------------------------------------------------- *)

module Thread_read = struct
  let items_default_limit = 25
  let items_max_limit = 100

  (* Page size is the requested limit (or the default) clamped to
     [1, 100] for items and timeline alike. *)
  let page_size_of limit =
    clamp 1 items_max_limit (opt_or items_default_limit limit)

  (* thread_metadata_list needs the local store; other stores are
     unsupported operation "list_metadata"; errors map through
     paginated_history_list_error. *)
  let metadata_list_unsupported = "list_metadata"

  let metadata_list_decision ~local_store =
    if local_store then "turn_cache_list" else "unsupported_list_metadata"

  (* thread_items_list cursor kinds for the debug log: none /
     opaque / item_anchor; the log line carries request id, cursor
     kind, item count, has-next-page, duration, success. *)
  let items_cursor_kind = function
    | None -> "none"
    | Some "opaque" -> "opaque"
    | Some _ -> "item_anchor"

  let items_list_log = "thread/items/list page load finished"
  let items_list_log_fields =
    [ "request_id"; "cursor_kind"; "item_count"; "has_next_page";
      "duration_ms"; "success" ]

  (* defer_images is ANDed with can_defer_images on both list and
     read: each deferred read reloads the containing SQLite item,
     so images stay inline on NFS and when the filesystem type is
     unknown (only Ok(false) allows deferral). *)
  let can_defer_images = function
    | Ok false -> true
    | Ok true -> false
    | Error _ -> false

  let defer_images_effective ~requested ~can_defer = requested && can_defer

  (* thread_item_rows projects on a blocking thread only when
     deferring AND some entry may hold a deferrable image; worker
     failure is internal_error "image reference worker failed";
     otherwise rows pass through Original. *)
  let item_rows_decision ~defer_images ~any_deferrable =
    if defer_images && any_deferrable then "spawn_blocking_project"
    else "original_rows"

  let image_reference_worker_error =
    R.internal_error "image reference worker failed"

  (* thread_image_read: single-image hydration, the entry must
     match both turn and item id, the read runs blocking with the
     source key; a missing entry or image is invalid_request
     "image is unavailable", a worker failure internal_error
     "image read worker failed". *)
  let image_unavailable_error = R.invalid_request "image is unavailable"
  let image_read_worker_error = R.internal_error "image read worker failed"

  let image_entry_matches ~entry_turn ~entry_item ~turn_id ~item_id =
    entry_turn = turn_id && entry_item = item_id

  let image_read_plan =
    [ "read_stored_items_single_hydration"; "find_turn_and_item";
      "spawn_blocking_read_image_with_source_key"; "return_image" ]

  (* thread_timeline_list parses the id first, clamps the page
     size, and returns data/next_cursor plus the realtime-session
     flag at page start. *)
  let timeline_response_fields =
    [ "data"; "next_cursor"; "active_realtime_session_at_page_start" ]

  (* thread_items_list_response_inner: defer_output is dropped
     unless a turn_id is present; an item anchor without a
     non-empty turn_id is invalid_params; sort defaults to Asc. *)
  let defer_output_effective ~defer_output ~turn_id_present =
    defer_output && turn_id_present

  let anchor_requires_turn_error =
    R.invalid_params "turnId is required when cursor is an item anchor"

  let anchor_guard ~has_anchor ~turn_id =
    if has_anchor && (turn_id = None || turn_id = Some "") then
      Error anchor_requires_turn_error
    else Ok ()

  let items_sort_direction = function
    | Some "desc" -> "desc"
    | _ -> "asc"

  (* read_stored_items: itemIds must hold 1..=100 ids
     (invalid_request, checked before the thread id parse); page
     size is exactly the id count. *)
  let item_ids_guard count =
    if count >= 1 && count <= items_max_limit then Ok ()
    else Error (R.invalid_request "itemIds must contain 1 to 100 IDs")

  let stored_items_page_size id_count = id_count

  (* query_thread_items error mapping: anchor InvalidRequest is
     invalid_params, plain InvalidRequest stays invalid_request,
     Unsupported is method_not_found "thread/items/{operation} is
     not supported yet", ThreadNotFound is the no-rollout
     invalid_request, the rest internal_error "failed to
     {operation} thread items: {err}"; operation is "read" when
     item_ids are present, else "list". *)
  let items_operation ~item_ids_present =
    if item_ids_present then "read" else "list"

  let query_items_error ~kind ~message ~anchor ~operation ~thread_id =
    match kind with
    | "invalid_request" ->
        if anchor then R.invalid_params message else R.invalid_request message
    | "unsupported" ->
        R.method_not_found
          (Printf.sprintf "thread/items/%s is not supported yet" operation)
    | "thread_not_found" ->
        R.invalid_request
          (Printf.sprintf "no rollout found for thread id %s" thread_id)
    | _ ->
        R.internal_error
          (Printf.sprintf "failed to %s thread items: %s" operation message)

  (* load_thread_turns_list_history: a stored thread without
     history is Internal "thread store did not return history for
     thread {id}"; the exact no-rollout message and a matching
     ThreadNotFound fall through to the live view; other
     InvalidRequest/Unsupported keep their class; an unloaded live
     thread is InvalidRequest "thread not loaded: {id}"; ephemeral
     live threads reject includeTurns. *)
  type read_view_error =
    | View_invalid_request of string
    | View_unsupported of string
    | View_internal of string

  let read_view_fallthrough ~kind ~message ~thread_id ~missing_thread_id =
    match kind with
    | "invalid_request" ->
        message = Printf.sprintf "no rollout found for thread id %s" thread_id
    | "thread_not_found" -> missing_thread_id = Some thread_id
    | _ -> false

  let history_missing_error thread_id =
    View_internal
      (Printf.sprintf "thread store did not return history for thread %s"
         thread_id)

  let thread_not_loaded_error thread_id =
    View_invalid_request (Printf.sprintf "thread not loaded: %s" thread_id)

  (* Search occurrences: invalid id first; no-rollout stays
     invalid_request, other store failures are internal_error
     "failed to search thread occurrences: {err}". *)
  let occurrences_error ~kind ~message ~thread_id =
    match kind with
    | "no_rollout" ->
        R.invalid_request
          (Printf.sprintf "no rollout found for thread id %s" thread_id)
    | _ ->
        R.internal_error
          (Printf.sprintf "failed to search thread occurrences: %s" message)

  (* Turns-list history load failures split the same way: the
     no-rollout message is swallowed for the live fallback, other
     failures keep their mapped class. *)
  let turns_history_fallthrough = read_view_fallthrough

  (* Conversation summary: by thread id or by rollout path (the
     path arm needs the local store); the fallback provider is the
     configured model provider id. *)
  let summary_source = function
    | "thread_id" -> "store_read_by_id"
    | "rollout_path" -> "local_store_read_by_path"
    | _ -> "invalid"

  let summary_not_found_error conversation_id =
    R.invalid_request
      (Printf.sprintf "no rollout found for conversation id %s" conversation_id)

  (* Local-history account scoping: only current-account-only on
     the local store scopes; API-key logins see all local history;
     threads with no creator ids or predating enforcement are
     shared. *)
  let local_history_scoped ~current_account_only ~local_store ~api_key_auth =
    current_account_only && local_store && not api_key_auth

  (* list_threads_common repeated cursor is an internal error, and
     list ids parse as invalid_params naming the id kind. *)
  let repeated_cursor_error =
    R.internal_error "thread listing returned a repeated cursor"

  let list_id_parse_error ~kind ~error =
    R.invalid_params (Printf.sprintf "invalid %s thread id: %s" kind error)

  let backwards_cursor ~position ~thread_id =
    Printf.sprintf "%s|%s" position thread_id
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension, registration only.       *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "live shutdown state|app-server/src/lib.rs|codex_appserver_live_in_process Live|state-compare|graceful-only repeat never forces";
      "live config warnings order|app-server/src/lib.rs|codex_appserver_live_in_process Live|notification-order|sqlite exec-policy project startup bwrap";
      "live startup config fallback|app-server/src/lib.rs|codex_appserver_live_in_process Live|state-compare|untrusted approval always propagates";
      "live no transport guard|app-server/src/lib.rs|codex_appserver_live_in_process Live|jsonrpc-bytes|wording splits on requirements policy";
      "live processor loop exit|app-server/src/lib.rs|codex_appserver_live_in_process Live|notification-order|disconnect all once snapshot gates break";
      "live sqlite recovery|app-server/src/lib.rs|codex_appserver_live_in_process Live|file-compare|each damaged path backed up at most once";
      "live analytics transport|app-server/src/lib.rs|codex_appserver_live_in_process Live|state-compare|off and unix report websocket";
      "in-process guaranteed delivery|app-server/src/in_process.rs|codex_appserver_live_in_process In_process|notification-order|exec extras and mcp boundaries park";
      "in-process sender errors|app-server/src/in_process.rs|codex_appserver_live_in_process In_process|jsonrpc-bytes|full would-block closed broken-pipe";
      "in-process start handshake|app-server/src/in_process.rs|codex_appserver_live_in_process In_process|jsonrpc-bytes|initialize id zero failure shuts down";
      "in-process duplicate request id|app-server/src/in_process.rs|codex_appserver_live_in_process In_process|jsonrpc-bytes|duplicate answered not forwarded";
      "in-process server request failback|app-server/src/in_process.rs|codex_appserver_live_in_process In_process|jsonrpc-bytes|full overloaded closed internal";
      "in-process mcp progress shed|app-server/src/in_process.rs|codex_appserver_live_in_process In_process|notification-order|capacity at most two sheds progress";
      "in-process shutdown drain|app-server/src/in_process.rs|codex_appserver_live_in_process In_process|state-compare|ack fires last after statsig";
      "thread resume head guards|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_resume|jsonrpc-bytes|closing before sandbox conflict";
      "thread resume v2 child|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_resume|jsonrpc-bytes|unloaded sub-agent wording pinned";
      "thread resume workspace restore|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_resume|state-compare|owned snapshot authoritative retarget first";
      "thread resume restore gates|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_resume|state-compare|effort cleared without model override";
      "thread resume response order|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_resume|notification-order|restored usage after response";
      "thread fork guard order|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_fork|jsonrpc-bytes|prediction attach source guards pinned";
      "thread fork boundary|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_fork|jsonrpc-bytes|paginated unsupported is method not found";
      "thread fork restore gates|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_fork|state-compare|latest settings only when restoring";
      "thread fork goal inherit|app-server/src/request_processors/thread_processor.rs|codex_appserver_live_in_process Thread_fork|notification-order|flush before inherit deferred skips";
      "turn start tool output|app-server/src/request_processors/turn_processor.rs|codex_appserver_turn_config_processors Turn|jsonrpc-bytes|guard order input name kind";
      "turn input limit|app-server/src/request_processors/turn_processor.rs|codex_appserver_turn_config_processors Turn|jsonrpc-bytes|one mebichar cap data fields pinned";
      "turn settings overrides|app-server/src/request_processors/turn_processor.rs|codex_appserver_turn_config_processors Turn|jsonrpc-bytes|writable roots environment gates";
      "turn steer not submitted|app-server/src/request_processors/turn_processor.rs|codex_appserver_turn_config_processors Turn|jsonrpc-bytes|review compact schema wordings";
      "turn interrupt decision|app-server/src/request_processors/turn_processor.rs|codex_appserver_turn_config_processors Turn|jsonrpc-bytes|empty turn id immediate success";
      "config read feature injection|app-server/src/request_processors/config_processor.rs|codex_appserver_turn_config_processors Config|jsonrpc-bytes|non-object features replaced";
      "config batch session defaults|app-server/src/request_processors/config_processor.rs|codex_appserver_turn_config_processors Config|state-compare|five keys skip reload";
      "config feature enablement|app-server/src/request_processors/config_processor.rs|codex_appserver_turn_config_processors Config|jsonrpc-bytes|invalid keys dropped joined warning";
      "config reload scopes|app-server/src/request_processors/config_processor.rs|codex_appserver_turn_config_processors Config|state-compare|incomplete forces all generation bumps";
      "thread items defer images|app-server/src/request_processors/thread_processor.rs|codex_appserver_turn_config_processors Thread_read|jsonrpc-bytes|nfs or unknown keeps inline";
      "thread image read|app-server/src/request_processors/thread_processor.rs|codex_appserver_turn_config_processors Thread_read|jsonrpc-bytes|unavailable vs worker failure";
      "thread items store errors|app-server/src/request_processors/thread_processor.rs|codex_appserver_turn_config_processors Thread_read|jsonrpc-bytes|anchor invalid params plain invalid request";
      "thread read view fallback|app-server/src/request_processors/thread_processor.rs|codex_appserver_turn_config_processors Thread_read|jsonrpc-bytes|exact no-rollout message falls through" ]

  let count = List.length entries
  let first_index = 151

  let split_entry entry =
    match split_on_char '|' entry with
    | [ name; upstream; occx; meth; deviation ] ->
        Some (name, upstream, occx, meth, deviation)
    | _ -> None

  let methods =
    dedupe_preserve
      (List.filter_map
         (fun entry ->
           match split_entry entry with
           | Some (_, _, _, meth, _) -> Some meth
           | None -> None)
         entries)
end

(* ---------------------------------------------------------------- *)
(* Precision: constants + ordering corners.                        *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("channel_capacity", "128");
      ("in_process_connection_id", "0");
      ("shutdown_timeout_secs", "5");
      ("shutdown_ack_timeout_secs", "35");
      ("analytics_flush_budget_secs", "25");
      ("mcp_input_slots", "2");
      ("max_user_input_text_chars", "1048576");
      ("thread_items_default_limit", "25");
      ("thread_items_max_limit", "100");
      ("config_reload_attempts_max", "4");
      ("supported_experimental_features",
       string_of_int (List.length Config.supported_experimental_features));
      ("differential_scan21_entries",
       string_of_int Differential_scan.count);
      ("scan_first_index", string_of_int Differential_scan.first_index) ]

  (* Embedded constants/endpoints/env names copied verbatim into
     code this round (copy-first rule); no credential value exists
     in this surface. *)
  let embedded_constants =
    [ A.Live.sqlite_recovery_summary; A.Live.log_format_env_var;
      A.Live.otel_service_name;
      A.Live.test_user_config_file_env_var;
      A.Live.message_board_client_name;
      Config.background_migration_feature;
      Turn.thread_settings_method ]

  let ordering_corners =
    [ "admissions sampled before running turn count";
      "outbound control biased over envelopes";
      "disconnect all sent once before break";
      "config warnings sqlite before exec-policy";
      "untrusted approval propagates before strict check";
      "no-transport guard before remote start";
      "persisted preference after remote start";
      "connection opened queued before session insert";
      "connection closed cleanup spawned before outbound check";
      "message board excluded from thread subscribers";
      "forced processor exit skips joins and statsig";
      "sqlite backup attempted once per path";
      "guaranteed event parks before ordinary try-send";
      "mcp progress shed before guaranteed check";
      "process replies polled while event parked";
      "duplicate request id answered not forwarded";
      "shutdown ack after analytics and statsig";
      "resume closing check before sandbox conflict";
      "shared permit rechecked after history load";
      "workspace retarget before validation";
      "restored usage after resume and fork responses";
      "fork prediction guards before attach guards";
      "fork goal flush before inherit";
      "tool output guards before input limit";
      "steer expected id before input limit";
      "interrupt registered before terminal event";
      "plugin toggle candidates collected before write";
      "saved account policy bound before config load";
      "local layers publish before guardian refresh";
      "ema fence before publication snapshot";
      "item ids count before thread id parse";
      "anchor error class differs from plain" ]

  (* Pure self-check values (not executed this round). *)
  let self_checks =
    [ ( "log format json",
        A.Live.log_format_of_env_value (Some " JSON ") = A.Live.Log_json );
      ( "log format default",
        A.Live.log_format_of_env_value (Some "yaml") = A.Live.Log_default );
      ( "shutdown graceful repeat",
        (let state, _, _ =
           A.Live.shutdown_on_signal A.Live.shutdown_state_default
             A.Live.Forceable ~connection_count:1 ~running_turn_count:1
         in
         let state, _, _ =
           A.Live.shutdown_on_signal state A.Live.Graceful_only
             ~connection_count:1 ~running_turn_count:1
         in
         not state.A.Live.forced) );
      ( "no transport wording",
        snd (A.Live.no_transport_error A.Live.Allowed)
        = "no transport configured; use --listen or enable remote control" );
      ( "analytics off websocket",
        A.Live.analytics_rpc_transport "off" = "websocket" );
      ( "exec goal delivery",
        A.In_process.requires_delivery ~client_name:"codex_exec"
          ~notification:"thread_goal_updated" ~will_retry:None
          ~item_payload:None ~agent_delivery:None );
      ( "tui goal not guaranteed",
        not
          (A.In_process.requires_delivery ~client_name:"codex-tui"
             ~notification:"thread_goal_updated" ~will_retry:None
             ~item_payload:None ~agent_delivery:None) );
      ( "mcp progress shed at two",
        A.In_process.mcp_progress_shed
          ~notification:"mcp_tool_call_progress" ~event_capacity:2 );
      ( "capacity clamp", A.In_process.channel_capacity_of 0 = 1 );
      ( "resume usage paginated",
        A.Thread_resume.token_usage_turn_id_present ~include_turns:false
          ~paginated_resume:true );
      ( "fork boundary latest",
        A.Thread_fork.fork_boundary_of ~last_turn_id:None
          ~before_turn_id:None
        = A.Thread_fork.Latest );
      ( "input limit exact ok",
        Turn.input_limit_guard Turn.max_user_input_text_chars = Ok () );
      ( "input limit over",
        Turn.input_limit_guard (Turn.max_user_input_text_chars + 1)
        <> Ok () );
      ( "session defaults",
        Config.session_defaults_only [ "model"; "personality" ] );
      ( "session defaults empty",
        not (Config.session_defaults_only []) );
      ( "page size clamp", Thread_read.page_size_of (Some 500) = 100 );
      ( "page size default", Thread_read.page_size_of None = 25 );
      ( "defer images nfs",
        not (Thread_read.can_defer_images (Ok true)) );
      ( "scan entries parse",
        List.for_all
          (fun e -> Differential_scan.split_entry e <> None)
          Differential_scan.entries );
      ( "scan count", Differential_scan.count = 36) ]
end
