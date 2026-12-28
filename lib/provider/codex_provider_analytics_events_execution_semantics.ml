(* Completeness deepening round 34 (2026-12-25): analytics
   events + facts execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing constructors earlier rounds left
   as schema tables: events.rs whole (TrackEventsRequest
   envelope, TrackEventRequest untagged variant table with
   event_type / isolated / api-key arms, artifact-operation
   request with skip-none turn_trigger, app/plugin/plugin-used/
   hook-run/install-requested metadata constructors incl. the
   originator product-client-id arms, compaction/goal params,
   guardian additional-permissions projection, reviewed-action
   internally-tagged table, guardian review track-context
   event_params with outcome-gated response id and token-usage
   projection, without-session / from-session result
   constructors, hook event-name/source/status normalization,
   current_runtime_metadata with the cached OS probe,
   subagent thread-started request + source name), facts.rs
   whole (track-events context builder, turn metadata trait
   surface, turn-codex-error projection with usage-limit window
   only from UsageLimitReached details, steer rejection
   conversions, enum wire spellings), accepted_lines.rs whole
   (unified-diff counting with hunk/header arms, fingerprint
   hash domain separation, fingerprint event request with the
   statically-empty line_fingerprints, repo-hash origin-first
   probe), model_fallback.rs / guardian_v2.rs / thread_hint.rs
   / mcp_runtime_refresh.rs request constructors with flattened
   phase/kind arms, and turn_critical_path.rs flattening
   (status, durations only when Complete, incomplete reasons
   skipped when empty).  Wire JSON is built directly in field
   order; Option fields serialize as null unless upstream skips
   them.  Overlap registered only: schema/wire tables from
   Codex_analytics_events_traces, runtime metadata + repo-hash
   probe from the round-17 queue module, sha1 from
   Codex_encoding_utilities; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module E = Codex_analytics_events_traces
module Q = Codex_provider_analytics_queue_delivery_root_semantics
module U = Codex_encoding_utilities

let registry_count = 54
let codex_provider_analytics_events_execution_registry_count =
  registry_count

(* ---------- JSON boundary helpers ---------- *)

let field name json = match J.get name json with Some v -> v | None -> J.Null
let field_string name json = J.get_string name json
let string_or_empty = function Some s -> s | None -> ""
let opt_str = function Some s -> J.str s | None -> J.Null
let opt_json json = match json with J.Null -> J.Null | v -> v

let fields_of = function J.Obj fields -> fields | _ -> []

(* turn_trigger reads through the TurnAnalyticsMetadata trait
   object at construction time; absent metadata is None. *)
let turn_trigger_of tracking =
  field_string "turn_trigger" (field "turn_metadata" tracking)

let skip_none_field name value =
  match value with None -> [] | Some v -> [ (name, J.str v) ]

(* ---------- facts.rs ---------- *)

type track_events_context = {
  model_slug : string;
  thread_id : string;
  turn_id : string;
  product_client_id : string;
  turn_metadata : J.t option;
}

let build_track_events_context ~model_slug ~thread_id ~turn_id
    ~product_client_id ~turn_metadata =
  { model_slug; thread_id; turn_id; product_client_id; turn_metadata }

let tracking_json ctx =
  J.obj
    [ ("model_slug", J.str ctx.model_slug);
      ("thread_id", J.str ctx.thread_id);
      ("turn_id", J.str ctx.turn_id);
      ("product_client_id", J.str ctx.product_client_id);
      ( "turn_metadata",
        match ctx.turn_metadata with Some m -> m | None -> J.Null ) ]

let tracking_of_json json =
  { model_slug = string_or_empty (field_string "model_slug" json);
    thread_id = string_or_empty (field_string "thread_id" json);
    turn_id = string_or_empty (field_string "turn_id" json);
    product_client_id =
      string_or_empty (field_string "product_client_id" json);
    turn_metadata =
      (match field "turn_metadata" json with
       | J.Null -> None
       | m -> Some m) }

(* TurnAnalyticsMetadata trait surface. *)
let turn_metadata_methods =
  [ "root_turn_id"; "turn_trigger"; "codex_turn_source" ]

let root_turn_id_of tracking =
  field_string "root_turn_id" (field "turn_metadata" tracking)

let codex_turn_source_of tracking =
  field_string "codex_turn_source" (field "turn_metadata" tracking)

(* TurnCodexError::from_codex_err: kind/subreason/http status
   pass through; the usage-limit window is Some only for
   UsageLimitReached details. *)
let turn_codex_error_of = E.turn_codex_error_of

let turn_codex_error_fact ~thread_id ~turn_id ~kind ~subreason
    ~http_status_code ~details =
  let error =
    turn_codex_error_of ~kind ~subreason ~http_status_code ~details
  in
  J.obj
    [ ("turn_id", J.str turn_id); ("thread_id", J.str thread_id);
      ( "error",
        J.obj
          [ ("kind", J.str error.E.kind);
            ("subreason", opt_str error.E.subreason);
            ( "http_status_code",
              match error.E.http_status_code with
              | Some code -> J.int code
              | None -> J.Null );
            ( "usage_limit_window_minutes",
              match error.E.usage_limit_window_minutes with
              | Some minutes -> J.int minutes
              | None -> J.Null ) ] ) ]

(* Steer rejection conversions (facts.rs From impls). *)
let steer_rejection_of_request_error =
  E.steer_rejection_of_request_error

let steer_rejection_of_input_error = E.steer_rejection_of_input_error

let steer_rejection_of_json_rpc_error error =
  match field_string "kind" error with
  | Some "TurnSteer" ->
      steer_rejection_of_request_error
        (string_or_empty (field_string "error" error))
  | Some "Input" ->
      steer_rejection_of_input_error
        (string_or_empty (field_string "error" error))
  | _ -> None

(* Enum wire spellings ride the production tables. *)
let wire_spelling = E.wire_spelling
let all_wire_tables = E.all_wire_tables
let analytics_fact_variants = E.analytics_fact_variants
let custom_analytics_fact_variants = E.custom_analytics_fact_variants

(* ---------- events.rs: envelope + variant table ---------- *)

let track_events_request events = J.obj [ ("events", J.arr events) ]

let event_schemas = E.event_schemas
let event_schema_of_variant = E.event_schema_of_variant
let event_type_of_variant = E.event_type_of_variant
let guardian_v2_event_type = E.guardian_v2_event_type

(* event_type over wire JSON: the request's own event_type. *)
let event_type event = Q.event_type event

let should_send_in_isolated_request event =
  Q.should_send_in_isolated_request event

let can_send_with_api_key_auth event = Q.can_send_with_api_key_auth event

let plugin_state_event_type = E.plugin_state_event_type

(* ---------- runtime metadata (cached OS probe) ---------- *)

let runtime_metadata_cache = ref None

let current_runtime_metadata () =
  match !runtime_metadata_cache with
  | Some metadata -> metadata
  | None ->
      let metadata = Q.current_runtime_metadata () in
      runtime_metadata_cache := Some metadata;
      metadata

let app_server_client_metadata ~product_client_id ~client_name
    ~client_version ~rpc_transport ~experimental_api_enabled =
  J.obj
    [ ("product_client_id", J.str product_client_id);
      ("client_name", opt_str client_name);
      ("client_version", opt_str client_version);
      ("rpc_transport", J.str rpc_transport);
      ( "experimental_api_enabled",
        match experimental_api_enabled with
        | Some value -> J.bool value
        | None -> J.Null ) ]

(* ---------- artifact operation ---------- *)

(* codex_artifact_operation_event_request: turn_trigger skips
   when None; runtime is the current metadata. *)
let artifact_operation_event_request tracking operation =
  let turn_trigger = turn_trigger_of tracking in
  J.obj
    [ ("event_type", J.str "codex_artifact_operation");
      ( "event_params",
        J.obj
          (skip_none_field "turn_trigger" turn_trigger
          @ [ ("thread_id", field "thread_id" tracking);
              ("turn_id", field "turn_id" tracking);
              ("item_id", field "item_id" operation);
              ("lifecycle", field "lifecycle" operation);
              ("occurred_at_ms", field "occurred_at_ms" operation);
              ( "product_client_id",
                field "product_client_id" tracking );
              ("runtime", current_runtime_metadata ());
              ("model_slug", field "model_slug" tracking);
              ("plugin_id", field "plugin_id" operation);
              ("script_path", field "script_path" operation);
              ("skill", field "skill" operation);
              ("artifact_type", field "artifact_type" operation);
              ("operation_kind", field "operation_kind" operation);
              ( "expected_output_count",
                field "expected_output_count" operation );
              ("output_format", field "output_format" operation);
              ( "execution_backend",
                field "execution_backend" operation ) ]) ) ]

(* ---------- app / plugin / hook metadata ---------- *)

let app_metadata tracking app =
  J.obj
    (skip_none_field "turn_trigger" (turn_trigger_of tracking)
    @ [ ("connector_id", field "connector_id" app);
        ("thread_id", field "thread_id" tracking);
        ("turn_id", field "turn_id" tracking);
        ("app_name", field "app_name" app);
        ("product_client_id", field "product_client_id" tracking);
        ("invoke_type", field "invocation_type" app);
        ("model_slug", field "model_slug" tracking) ])

(* codex_plugin_metadata_with_product_client_id: capability
   summary projects to has_skills / mcp count / connector ids;
   install telemetry defaults unless the From arm supplies it. *)
let plugin_metadata_with_product_client_id plugin product_client_id
    install_telemetry =
  let summary = field "capability_summary" plugin in
  let has_summary = summary <> J.Null in
  let plugin_id = field "plugin_id" plugin in
  let plugin_key =
    match plugin_id with
    | J.Null -> J.Null
    | J.Str key -> J.str key
    | obj ->
        let name = string_or_empty (field_string "plugin_name" obj) in
        let marketplace =
          string_or_empty (field_string "marketplace_name" obj)
        in
        if name = "" then J.Null
        else J.str (name ^ "@" ^ marketplace)
  in
  J.obj
    [ ("install_telemetry", install_telemetry);
      ("plugin_id", plugin_key);
      ("remote_plugin_id", field "remote_plugin_id" plugin);
      ( "plugin_name",
        match plugin_id with
        | J.Obj _ -> field "plugin_name" plugin_id
        | _ -> J.Null );
      ( "marketplace_name",
        match plugin_id with
        | J.Obj _ -> field "marketplace_name" plugin_id
        | _ -> J.Null );
      ( "has_skills",
        if has_summary then field "has_skills" summary else J.Null );
      ( "mcp_server_count",
        if has_summary then
          J.int
            (List.length
               (match J.get_list "mcp_server_names" summary with
                | Some xs -> xs
                | None -> []))
        else J.Null );
      ( "connector_ids",
        if has_summary then field "app_connector_ids" summary
        else J.Null );
      ("product_client_id", J.str product_client_id) ]

let default_install_telemetry =
  J.obj
    [ ("source", J.Null); ("marketplace_name", J.Null);
      ("plugin_name", J.Null) ]

(* codex_plugin_metadata: product client id is the originator. *)
let plugin_metadata ~originator plugin =
  plugin_metadata_with_product_client_id plugin originator
    default_install_telemetry

(* From<PluginEventMetadata>: install telemetry carried over. *)
let plugin_metadata_from_event_metadata ~originator metadata =
  plugin_metadata_with_product_client_id
    (field "plugin" metadata) originator
    (field "install_telemetry" metadata)

let plugin_install_requested_metadata ~originator tracking request =
  let plugins =
    match J.get_list "plugins" request with
    | Some xs -> xs
    | None -> []
  in
  J.obj
    [ ("suggestion_id", field "suggestion_id" request);
      ( "plugins",
        J.arr
          (List.map
             (fun plugin ->
               J.obj
                 [ ("plugin_id", field "plugin_id" plugin);
                   ( "remote_plugin_id",
                     field "remote_plugin_id" plugin );
                   ("plugin_name", field "plugin_name" plugin);
                   ("connector_ids", field "connector_ids" plugin) ])
             plugins) );
      ("source", field "source" request);
      ("thread_id", field "thread_id" tracking);
      ("turn_id", field "turn_id" tracking);
      ("model_slug", field "model_slug" tracking);
      ("product_client_id", J.str originator) ]

(* codex_plugin_used_metadata: mcp names cloned before the
   plugin metadata consumes the summary; product client id is
   the tracking context's, not the originator. *)
let plugin_used_metadata tracking plugin =
  let summary = field "capability_summary" plugin in
  let mcp_server_names =
    if summary = J.Null then J.Null
    else field "mcp_server_names" summary
  in
  J.obj
    (skip_none_field "turn_trigger" (turn_trigger_of tracking)
    @ [ ( "plugin",
          plugin_metadata_with_product_client_id plugin
            (string_or_empty
               (field_string "product_client_id" tracking))
            default_install_telemetry );
        ("mcp_server_names", mcp_server_names);
        ("thread_id", field "thread_id" tracking);
        ("turn_id", field "turn_id" tracking);
        ("model_slug", field "model_slug" tracking) ])

let hook_event_name = function
  | "PreToolUse" -> Some "PreToolUse"
  | "PermissionRequest" -> Some "PermissionRequest"
  | "PostToolUse" -> Some "PostToolUse"
  | "PreCompact" -> Some "PreCompact"
  | "PostCompact" -> Some "PostCompact"
  | "PreModelRequest" -> Some "PreModelRequest"
  | "PostModelRequest" -> Some "PostModelRequest"
  | "SessionStart" -> Some "SessionStart"
  | "SessionEnd" -> Some "SessionEnd"
  | "UserPromptSubmit" -> Some "UserPromptSubmit"
  | "SubagentStart" -> Some "SubagentStart"
  | "SubagentStop" -> Some "SubagentStop"
  | "Stop" -> Some "Stop"
  | "Interrupt" -> Some "Interrupt"
  | _ -> None

let hook_source = function
  | "System" -> Some "system"
  | "User" -> Some "user"
  | "Project" -> Some "project"
  | "Mdm" -> Some "mdm"
  | "SessionFlags" -> Some "session_flags"
  | "Plugin" -> Some "plugin"
  | "CloudRequirements" -> Some "cloud_requirements"
  | "CloudManagedConfig" -> Some "cloud_managed_config"
  | "LegacyManagedConfigFile" -> Some "legacy_managed_config_file"
  | "LegacyManagedConfigMdm" -> Some "legacy_managed_config_mdm"
  | "Unknown" -> Some "unknown"
  | _ -> None

(* analytics_hook_status: Running is unexpected and normalized
   defensively to Failed. *)
let hook_status status = if status = "running" then "failed" else status

let hook_run_metadata tracking hook =
  J.obj
    (skip_none_field "turn_trigger" (turn_trigger_of tracking)
    @ [ ("thread_id", field "thread_id" tracking);
        ("turn_id", field "turn_id" tracking);
        ("product_client_id", field "product_client_id" tracking);
        ("model_slug", field "model_slug" tracking);
        ( "hook_name",
          opt_str
            (Option.bind (field_string "event_name" hook)
               hook_event_name) );
        ( "hook_source",
          opt_str
            (Option.bind (field_string "hook_source" hook)
               hook_source) );
        ("handler_type", field "handler_type" hook);
        ("execution_mode", field "execution_mode" hook);
        ( "status",
          match field_string "status" hook with
          | Some status -> J.str (hook_status status)
          | None -> J.Null ) ])

(* ---------- compaction / goal params ---------- *)

let compaction_event_params input ~session_id ~app_server_client
    ~runtime ~thread_source ~subagent_source ~parent_thread_id =
  J.obj
    [ ("thread_id", field "thread_id" input);
      ("session_id", J.str session_id);
      ("turn_id", field "turn_id" input);
      ("app_server_client", app_server_client);
      ("runtime", runtime);
      ("thread_source", opt_json thread_source);
      ("subagent_source", opt_str subagent_source);
      ("parent_thread_id", opt_str parent_thread_id);
      ("trigger", field "trigger" input);
      ("reason", field "reason" input);
      ("implementation", field "implementation" input);
      ("phase", field "phase" input);
      ("strategy", field "strategy" input);
      ("status", field "status" input);
      ("voice_session_id", J.Null);
      ("codex_error_kind", field "codex_error_kind" input);
      ( "codex_error_http_status_code",
        field "codex_error_http_status_code" input );
      ( "usage_limit_window_minutes",
        field "usage_limit_window_minutes" input );
      ( "active_context_tokens_before",
        field "active_context_tokens_before" input );
      ( "active_context_tokens_after",
        field "active_context_tokens_after" input );
      ("retained_image_count", field "retained_image_count" input);
      ( "compaction_summary_tokens",
        field "compaction_summary_tokens" input );
      ("cached_input_tokens", field "cached_input_tokens" input);
      ( "cache_write_input_tokens",
        field "cache_write_input_tokens" input );
      ("started_at", field "started_at" input);
      ("completed_at", field "completed_at" input);
      ("duration_ms", field "duration_ms" input) ]

let goal_event_params input ~session_id ~app_server_client ~runtime
    ~thread_source ~subagent_source ~parent_thread_id =
  J.obj
    [ ("thread_id", field "thread_id" input);
      ("session_id", J.str session_id);
      ("turn_id", field "turn_id" input);
      ("app_server_client", app_server_client);
      ("runtime", runtime);
      ("thread_source", opt_json thread_source);
      ("subagent_source", opt_str subagent_source);
      ("parent_thread_id", opt_str parent_thread_id);
      ("goal_id", field "goal_id" input);
      ("event_kind", field "event_kind" input);
      ("goal_status", field "goal_status" input);
      ("has_token_budget", field "has_token_budget" input);
      ( "cumulative_tokens_accounted",
        field "cumulative_tokens_accounted" input );
      ( "cumulative_time_accounted_seconds",
        field "cumulative_time_accounted_seconds" input ) ]

(* ---------- guardian review ---------- *)

(* GuardianAdditionalPermissions::from: only network.enabled
   crosses. *)
let guardian_additional_permissions profile =
  let network = field "network" profile in
  J.obj
    [ ( "network",
        if network = J.Null then J.Null
        else J.obj [ ("enabled", field "enabled" network) ] ) ]

let guardian_reviewed_action_wire = E.guardian_reviewed_action_wire

type guardian_track_context = {
  thread_id : string;
  turn_id : string;
  root_turn_id : string option;
  review_id : string;
  target_item_id : string option;
  approval_request_source : string;
  reviewed_action : J.t;
  review_timeout_ms : int;
  started_at_ms : int;
}

let guardian_track_context_new ~thread_id ~turn_id ~root_turn_id
    ~review_id ~target_item_id ~approval_request_source
    ~reviewed_action ~review_timeout_ms ~now_ms =
  { thread_id; turn_id; root_turn_id; review_id; target_item_id;
    approval_request_source; reviewed_action; review_timeout_ms;
    started_at_ms = now_ms }

(* without_session: denied / failed-closed / attempt 1, every
   session field None. *)
let guardian_result_without_session =
  J.obj
    [ ("guardian_context_mode", J.Null);
      ("decision", J.str "denied");
      ("terminal_status", J.str "failed_closed");
      ("failure_reason", J.Null); ("attempt_count", J.int 1);
      ("context_changed", J.bool false); ("risk_level", J.Null);
      ("user_authorization", J.Null); ("outcome", J.Null);
      ("guardian_response_id", J.Null);
      ("guardian_thread_id", J.Null);
      ("guardian_session_kind", J.Null);
      ("guardian_model", J.Null);
      ("guardian_reasoning_effort", J.Null);
      ("guardian_default_review_model_id", J.Null);
      ("guardian_catalog_contains_auto_review", J.Null);
      ("guardian_review_model_overridden", J.Null);
      ("guardian_review_model_override", J.Null);
      ("guardian_model_provider_id", J.Null);
      ("had_prior_review_context", J.Null);
      ("reviewed_action_truncated", J.bool false);
      ("token_usage", J.Null); ("time_to_first_token_ms", J.Null) ]

(* from_session: session fields filled over without_session. *)
let guardian_result_from_session params =
  let base = fields_of guardian_result_without_session in
  let overrides =
    [ ("guardian_thread_id", field "guardian_thread_id" params);
      ("guardian_session_kind", field "guardian_session_kind" params);
      ("guardian_model", field "guardian_model" params);
      ( "guardian_reasoning_effort",
        field "guardian_reasoning_effort" params );
      ( "guardian_default_review_model_id",
        field "guardian_default_review_model_id" params );
      ( "guardian_catalog_contains_auto_review",
        field "guardian_catalog_contains_auto_review" params );
      ( "guardian_review_model_overridden",
        field "guardian_review_model_overridden" params );
      ( "guardian_review_model_override",
        field "guardian_review_model_override" params );
      ( "guardian_model_provider_id",
        field "guardian_model_provider_id" params );
      ( "had_prior_review_context",
        field "had_prior_review_context" params ) ]
  in
  J.obj
    (List.map
       (fun (k, v) ->
         match List.assoc_opt k overrides with
         | Some override -> (k, override)
         | None -> (k, v))
       base)

(* event_params: response id only when an outcome exists (a
   cached approval or cancellation can supersede the sampled
   verdict); tool_call_count is statically None; timestamps
   truncate ms to seconds; token usage projects per-field. *)
let guardian_event_params context result ~completed_at_ms
    ~elapsed_ms =
  let usage = field "token_usage" result in
  let usage_field name =
    if usage = J.Null then J.Null else field name usage
  in
  let outcome = field "outcome" result in
  J.obj
    [ ("guardian_context_mode", field "guardian_context_mode" result);
      ("thread_id", J.str context.thread_id);
      ("turn_id", J.str context.turn_id);
      ("root_turn_id", opt_str context.root_turn_id);
      ("review_id", J.str context.review_id);
      ("target_item_id", opt_str context.target_item_id);
      ( "approval_request_source",
        J.str context.approval_request_source );
      ("reviewed_action", context.reviewed_action);
      ( "reviewed_action_truncated",
        field "reviewed_action_truncated" result );
      ("decision", field "decision" result);
      ("terminal_status", field "terminal_status" result);
      ("failure_reason", field "failure_reason" result);
      ("attempt_count", field "attempt_count" result);
      ("risk_level", field "risk_level" result);
      ("user_authorization", field "user_authorization" result);
      ("outcome", outcome);
      ( "guardian_response_id",
        if outcome = J.Null then J.Null
        else field "guardian_response_id" result );
      ("guardian_thread_id", field "guardian_thread_id" result);
      ("guardian_session_kind", field "guardian_session_kind" result);
      ("guardian_model", field "guardian_model" result);
      ( "guardian_reasoning_effort",
        field "guardian_reasoning_effort" result );
      ( "guardian_default_review_model_id",
        field "guardian_default_review_model_id" result );
      ( "guardian_catalog_contains_auto_review",
        field "guardian_catalog_contains_auto_review" result );
      ( "guardian_review_model_overridden",
        field "guardian_review_model_overridden" result );
      ( "guardian_review_model_override",
        field "guardian_review_model_override" result );
      ( "guardian_model_provider_id",
        field "guardian_model_provider_id" result );
      ( "had_prior_review_context",
        field "had_prior_review_context" result );
      ("review_timeout_ms", J.int context.review_timeout_ms);
      ("tool_call_count", J.Null);
      ("time_to_first_token_ms", field "time_to_first_token_ms" result);
      ("completion_latency_ms", J.int elapsed_ms);
      ("started_at", J.int (context.started_at_ms / 1000));
      ("completed_at", J.int (completed_at_ms / 1000));
      ("input_tokens", usage_field "input_tokens");
      ("cached_input_tokens", usage_field "cached_input_tokens");
      ( "cache_write_input_tokens",
        usage_field "cache_write_input_tokens" );
      ("output_tokens", usage_field "output_tokens");
      ( "reasoning_output_tokens",
        usage_field "reasoning_output_tokens" );
      ("total_tokens", usage_field "total_tokens") ]

let guardian_review_payload ~session_id ~app_server_client ~runtime
    event_params =
  J.obj
    ([ ("session_id", J.str session_id);
       ("app_server_client", app_server_client);
       ("runtime", runtime) ]
    @ fields_of event_params)

(* ---------- subagent thread started ---------- *)

let subagent_source_name source =
  string_or_empty (field_string "kind" source)

let subagent_thread_started_event_request input =
  J.obj
    [ ("event_type", J.str "codex_thread_initialized");
      ( "event_params",
        J.obj
          [ ("thread_id", field "thread_id" input);
            ("session_id", field "session_id" input);
            ( "app_server_client",
              app_server_client_metadata
                ~product_client_id:
                  (string_or_empty
                     (field_string "product_client_id" input))
                ~client_name:(field_string "client_name" input)
                ~client_version:(field_string "client_version" input)
                ~rpc_transport:"in_process"
                ~experimental_api_enabled:None );
            ("runtime", current_runtime_metadata ());
            ("model", field "model" input);
            ("ephemeral", field "ephemeral" input);
            ("is_worktree", J.Null);
            ("thread_source", field "thread_source" input);
            ("initialization_mode", field "initialization_mode" input);
            ( "subagent_source",
              J.str
                (subagent_source_name
                   (field "subagent_source" input)) );
            ("parent_thread_id", field "parent_thread_id" input);
            ( "forked_from_thread_id",
              field "forked_from_thread_id" input );
            ("created_at", field "created_at" input) ] ) ]

(* ---------- accepted_lines.rs ---------- *)

(* Counting: diff --git resets the hunk, @@ opens it, file
   headers outside a hunk are skipped, hunk lines that look
   like headers count. *)
let accepted_line_counts_from_unified_diff diff =
  let starts_with prefix s =
    let n = String.length prefix in
    String.length s >= n && String.sub s 0 n = prefix
  in
  let in_hunk = ref false in
  let added = ref 0 in
  let deleted = ref 0 in
  List.iter
    (fun line ->
      if starts_with "diff --git " line then in_hunk := false
      else if starts_with "@@ " line then in_hunk := true
      else if
        (not !in_hunk)
        && (starts_with "+++ " line || starts_with "--- " line)
      then ()
      else if starts_with "+" line then incr added
      else if starts_with "-" line then incr deleted)
    (String.split_on_char '\n' diff);
  (!added, !deleted)

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

(* fingerprint_hash: sha1 over "file-line-v1\0" ^ domain ^ "\0"
   ^ value, lowercase hex. *)
let fingerprint_hash ~domain ~value =
  hex_of_bytes (U.sha1 ("file-line-v1\000" ^ domain ^ "\000" ^ value))

(* The wire event_type uses underscores; the params repeat the
   dotted input event_type; line_fingerprints is statically
   empty for warehouse schema compatibility. *)
let accepted_line_fingerprint_event_requests ~event_type ~turn_id
    ~thread_id ~product_surface ~model_slug ~completed_at ~repo_hash
    ~added ~deleted =
  [ J.obj
      [ ("event_type", J.str "codex_accepted_line_fingerprints");
        ( "event_params",
          J.obj
            [ ("event_type", J.str event_type);
              ("turn_id", J.str turn_id);
              ("thread_id", J.str thread_id);
              ("product_surface", opt_str product_surface);
              ("model_slug", opt_str model_slug);
              ("completed_at", J.int completed_at);
              ("repo_hash", opt_str repo_hash);
              ("accepted_added_lines", J.int added);
              ("accepted_deleted_lines", J.int deleted);
              ("line_fingerprints", J.arr []) ] ) ] ]

let accepted_line_repo_hash_for_cwd = Q.accepted_line_repo_hash_for_cwd

(* ---------- model_fallback / guardian_v2 / hint / refresh ---------- *)

let model_fallback_event_type = "codex_model_fallback"
let model_fallback_schema_version = 1

(* Phase flattening: internally tagged on "phase". *)
let model_fallback_phase_json phase =
  match field_string "phase" phase with
  | Some "evaluated" ->
      [ ("phase", J.str "evaluated");
        ("skip_reason", field "skip_reason" phase) ]
  | Some "retry_started" -> [ ("phase", J.str "retry_started") ]
  | Some "retry_finished" ->
      [ ("phase", J.str "retry_finished");
        ("outcome", field "outcome" phase);
        ("duration_ms", field "duration_ms" phase) ]
  | _ -> fields_of phase

let model_fallback_event_request ~session_id ~app_server_client
    ~runtime ~occurred_at_ms event =
  let phase = model_fallback_phase_json (field "phase" event) in
  let event_fields =
    List.filter (fun (k, _) -> k <> "phase") (fields_of event)
  in
  J.obj
    [ ("event_type", J.str model_fallback_event_type);
      ( "event_params",
        J.obj
          ([ ("schema_version", J.int model_fallback_schema_version);
             ("occurred_at_ms", J.int occurred_at_ms);
             ("session_id", J.str session_id);
             ("app_server_client", app_server_client);
             ("runtime", runtime) ]
          @ event_fields @ phase) ) ]

(* GuardianV2 kind flattening: untagged classification /
   fast-decision arms; event_type depends on the kind. *)
let guardian_v2_kind_json kind =
  match field_string "kind" kind with
  | Some "Classification" ->
      [ ("guardian_context_mode", field "guardian_context_mode" kind);
        ("outcome", field "outcome" kind);
        ("risk_level", field "risk_level" kind);
        ("duration_ms", field "duration_ms" kind);
        ("classifier_turn_id", field "classifier_turn_id" kind) ]
  | Some "FastDecision" -> [ ("decision", field "decision" kind) ]
  | _ -> fields_of kind

let guardian_v2_event_request ~session_id ~app_server_client ~runtime
    ~thread_source ~subagent_source ~parent_thread_id event =
  let kind_name =
    string_or_empty (field_string "kind" (field "kind" event))
  in
  let event_fields =
    List.filter (fun (k, _) -> k <> "kind") (fields_of event)
  in
  J.obj
    [ ( "event_type",
        J.str
          (match guardian_v2_event_type kind_name with
           | Some value -> value
           | None -> "") );
      ( "event_params",
        J.obj
          ([ ("session_id", J.str session_id);
             ("app_server_client", app_server_client);
             ("runtime", runtime);
             ("thread_source", opt_json thread_source);
             ("subagent_source", opt_str subagent_source);
             ("parent_thread_id", opt_str parent_thread_id) ]
          @ event_fields
          @ guardian_v2_kind_json (field "kind" event)) ) ]

let thread_hint_status_event_request ~session_id ~app_server_client
    ~runtime ~thread_source ~subagent_source ~parent_thread_id event =
  J.obj
    [ ("event_type", J.str "codex_thread_hint_status");
      ( "event_params",
        J.obj
          [ ("thread_id", field "thread_id" event);
            ("session_id", J.str session_id);
            ("app_server_client", app_server_client);
            ("runtime", runtime);
            ("thread_source", opt_json thread_source);
            ("subagent_source", opt_str subagent_source);
            ("parent_thread_id", opt_str parent_thread_id);
            ("status", field "status" event);
            ("occurred_at_ms", field "occurred_at_ms" event) ] ) ]

let mcp_runtime_refresh_event_request ~session_id ~app_server_client
    ~runtime ~thread_source ~subagent_source ~parent_thread_id event =
  J.obj
    [ ("event_type", J.str "codex_mcp_runtime_refresh_event");
      ( "event_params",
        J.obj
          [ ("thread_id", field "thread_id" event);
            ("session_id", J.str session_id);
            ("app_server_client", app_server_client);
            ("runtime", runtime);
            ("reasons", field "reasons" event);
            ("occurred_at_ms", field "occurred_at_ms" event);
            ("thread_source", opt_json thread_source);
            ("subagent_source", opt_str subagent_source);
            ("parent_thread_id", opt_str parent_thread_id) ] ) ]

(* ---------- turn_critical_path.rs ---------- *)

type critical_path =
  | Disabled
  | Incomplete of string list
  | Complete of J.t

let critical_path_status = function
  | Disabled -> "disabled"
  | Incomplete _ -> "incomplete"
  | Complete _ -> "complete"

let critical_path_durations = function
  | Complete durations -> Some durations
  | Disabled | Incomplete _ -> None

(* Flattening: durations are None unless Complete (missing
   capture never becomes a zero measurement); incomplete
   reasons skip when empty. *)
let critical_path_event_params path =
  let durations = critical_path_durations path in
  let duration_field name =
    match durations with
    | Some d -> field name d
    | None -> J.Null
  in
  let reasons =
    match path with Incomplete reasons -> reasons | _ -> []
  in
  J.obj
    ([ ("critical_path_status", J.str (critical_path_status path));
       ("critical_path_duration_ms", duration_field "duration_ms");
       ("critical_path_inference_ms", duration_field "inference_ms");
       ("critical_path_sampling_ms", duration_field "sampling_ms");
       ( "critical_path_sampling_engine_ttft_ms",
         duration_field "sampling_engine_ttft_ms" );
       ( "critical_path_sampling_engine_generation_ms",
         duration_field "sampling_engine_generation_ms" );
       ("critical_path_compaction_ms", duration_field "compaction_ms");
       ("critical_path_auto_review_ms", duration_field "auto_review_ms");
       ( "critical_path_auto_review_overhead_ms",
         duration_field "auto_review_overhead_ms" );
       ("critical_path_user_wait_ms", duration_field "user_wait_ms");
       ("critical_path_tools_ms", duration_field "tools_ms");
       ("critical_path_overhead_ms", duration_field "overhead_ms");
       ("critical_path_unknown_ms", duration_field "unknown_ms") ]
    @
    if reasons = [] then []
    else
      [ ( "critical_path_incomplete_reasons",
          J.arr (List.map J.str reasons) ) ])

(* ---------- remaining request constructors ---------- *)

(* SkillInvocation is the one variant with top-level extras
   (skill_id / skill_name beside event_type / event_params). *)
let skill_invocation_event_request ~skill_id ~skill_name params =
  J.obj
    [ ("event_type", J.str "skill_invocation");
      ("skill_id", J.str skill_id); ("skill_name", J.str skill_name);
      ("event_params", params) ]

let skill_invocation_params tracking invocation ~voice_session_id =
  J.obj
    (skip_none_field "turn_trigger" (turn_trigger_of tracking)
    @ [ ("product_client_id", field "product_client_id" tracking);
        ("skill_scope", field "skill_scope" invocation);
        ("plugin_id", field "plugin_id" invocation);
        ("remote_plugin_id", field "remote_plugin_id" invocation);
        ("thread_id", field "thread_id" tracking);
        ("turn_id", field "turn_id" tracking);
        ("voice_session_id", opt_str voice_session_id);
        ("invoke_type", field "invocation_type" invocation);
        ("model_slug", field "model_slug" tracking) ])

let thread_archive_event ~thread_id ~action ~occurred_at_ms
    ~app_server_client ~runtime ~thread_source ~parent_thread_id =
  J.obj
    [ ("event_type", J.str "codex_thread_archive_event");
      ( "event_params",
        J.obj
          [ ("thread_id", J.str thread_id);
            ("action", J.str action);
            ("occurred_at_ms", J.int occurred_at_ms);
            ("app_server_client", opt_json app_server_client);
            ("runtime", opt_json runtime);
            ("thread_source", opt_json thread_source);
            ("parent_thread_id", opt_str parent_thread_id) ] ) ]

let app_mentioned_event_request metadata =
  J.obj
    [ ("event_type", J.str "codex_app_mentioned");
      ("event_params", metadata) ]

let app_used_event_request metadata ~voice_session_id
    ~elicitation_type =
  J.obj
    [ ("event_type", J.str "codex_app_used");
      ( "event_params",
        J.obj
          [ ("app", metadata);
            ("voice_session_id", opt_str voice_session_id);
            ("elicitation_type", opt_str elicitation_type) ] ) ]

let hook_run_event_request metadata =
  J.obj
    [ ("event_type", J.str "codex_hook_run");
      ("event_params", metadata) ]

let plugin_used_event_request metadata =
  J.obj
    [ ("event_type", J.str "codex_plugin_used");
      ("event_params", metadata) ]

let plugin_install_requested_event_request metadata =
  J.obj
    [ ("event_type", J.str "codex_plugin_install_requested");
      ("event_params", metadata) ]

(* Plugin lifecycle requests key their event_type off the
   state; an unknown state has no request. *)
let plugin_event_request ~originator state plugin =
  match plugin_state_event_type state with
  | None -> None
  | Some event_type ->
      Some
        (J.obj
           [ ("event_type", J.str event_type);
             ( "event_params",
               plugin_metadata_from_event_metadata ~originator
                 plugin ) ])

let plugin_install_failed_event_request ~originator ~plugin ~source
    ~error_type ~sub_error_type =
  J.obj
    [ ("event_type", J.str "codex_plugin_install_failed");
      ( "event_params",
        J.obj
          [ ( "plugin",
              plugin_metadata_from_event_metadata ~originator plugin );
            ("source", J.str source);
            ("error_type", J.str error_type);
            ("sub_error_type", opt_str sub_error_type) ] ) ]

let external_agent_import_event_request ~completed metadata =
  J.obj
    [ ( "event_type",
        J.str
          (if completed then
             "codex_onboarding_external_agent_import_complete"
           else "codex_onboarding_external_agent_import_failure") );
      ("event_params", metadata) ]

let compaction_event_request params =
  J.obj
    [ ("event_type", J.str "codex_compaction_event");
      ("event_params", params) ]

let goal_event_request params =
  J.obj
    [ ("event_type", J.str "codex_goal_event");
      ("event_params", params) ]

let guardian_review_event_request payload =
  J.obj
    [ ("event_type", J.str "codex_guardian_review");
      ("event_params", payload) ]

(* Turn-steer params carry the steer event beside the session
   envelope. *)
let turn_steer_event_request ~session_id ~app_server_client ~runtime
    ~thread_id steer =
  J.obj
    [ ("event_type", J.str "codex_turn_steer_event");
      ( "event_params",
        J.obj
          ([ ("thread_id", J.str thread_id);
             ("session_id", J.str session_id);
             ("app_server_client", app_server_client);
             ("runtime", runtime) ]
          @ fields_of steer) ) ]
