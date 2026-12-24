(* Completeness deepening round 5 (overall round 4, appserver line):
   behavioral 1:1 transcription of generic-note Partial modules
   config_manager_service.rs and
   request_processors/config_processor.rs (openai/codex 52baeae).
   Key-path parsing, merge/clear semantics, override metadata,
   requirements-to-API mapping and reload decision tables; live
   config-layer loading, TOML persistence and thread refresh
   backends stay in COVERAGE.md.  TOML values ride as Codex_json
   values (tables = objects, arrays = arrays). *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let transcribed_modules =
  [
    ("app-server/src/config_manager_service.rs", 1148);
    ("app-server/src/request_processors/config_processor.rs", 1660);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* ---------- config_manager_service.rs: errors ---------- *)

type config_write_error_code =
  | Config_layer_readonly
  | Config_requirement_readonly
  | Config_version_conflict
  | Config_validation_error
  | Config_path_not_found
  | Config_schema_unknown_key
  | User_layer_not_found

let config_write_error_code_wire = function
  | Config_layer_readonly -> "configLayerReadonly"
  | Config_requirement_readonly -> "configRequirementReadonly"
  | Config_version_conflict -> "configVersionConflict"
  | Config_validation_error -> "configValidationError"
  | Config_path_not_found -> "configPathNotFound"
  | Config_schema_unknown_key -> "configSchemaUnknownKey"
  | User_layer_not_found -> "userLayerNotFound"

type config_manager_error =
  | Write_error of config_write_error_code * string
  | Io_error of string * string (* context, source *)
  | Json_error of string * string
  | Toml_error of string * string
  | Anyhow_error of string * string

let config_manager_error_message = function
  | Write_error (_, message) -> message
  | Io_error (context, source)
  | Json_error (context, source)
  | Toml_error (context, source)
  | Anyhow_error (context, source) ->
      context ^ ": " ^ source

let config_manager_write_error_code = function
  | Write_error (code, _) -> Some code
  | _ -> None

let write_error code message = Write_error (code, message)

(* ---------- read / config_read_response ---------- *)

let config_read_cwd_error err =
  Io_error ("failed to resolve config cwd to an absolute path", err)

let config_read_layers_error err =
  Io_error ("failed to read configuration layers", err)

let otel_redacted_placeholder = "[redacted]"

(* redact_otel_exporter_headers (otel_config.rs, applied here to the
   effective config and every included layer): mask every header
   value under exporter/trace_exporter/metrics_exporter.*.headers. *)
let redact_otel_exporter_headers otel =
  match otel with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (key, value) ->
             if
               List.mem key
                 [ "exporter"; "trace_exporter"; "metrics_exporter" ]
             then
               match value with
               | J.Object exporters ->
                   ( key,
                     J.Object
                       (List.map
                          (fun (name, config) ->
                            match config with
                            | J.Object config_fields ->
                                ( name,
                                  J.Object
                                    (List.map
                                       (fun (ck, cv) ->
                                         if ck = "headers" then
                                           match cv with
                                           | J.Object headers ->
                                               ( ck,
                                                 J.Object
                                                   (List.map
                                                      (fun (hk, _) ->
                                                        ( hk,
                                                          J.String
                                                            otel_redacted_placeholder
                                                        ))
                                                      headers) )
                                           | other -> (ck, other)
                                         else (ck, cv))
                                       config_fields) )
                            | other -> (name, other))
                          exporters) )
               | other -> (key, other)
             else (key, value))
           fields)
  | other -> other

let redact_config_otel config =
  match config with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (key, value) ->
             if key = "otel" then (key, redact_otel_exporter_headers value)
             else (key, value))
           fields)
  | other -> other

(* config_read_response transforms over the assembled pieces:
   allow_login_shell defaults to true only when unset; origins are
   empty iff exclude_origins = Some true, otherwise exact-managed
   and apps.* origins are dropped, apps origins are merged in, and
   packaged-defaults origins are removed; layers are included only
   on request and never include packaged defaults; otel headers are
   redacted in the config and in every included layer. *)
type config_origin = {
  origin_path : string;
  origin_source : string; (* layer source kind *)
  origin_exact_managed : bool;
}

let config_read_origins ~exclude_origins ~origins ~apps_origins =
  if exclude_origins = Some true then []
  else
    let kept =
      List.filter
        (fun origin ->
          (not origin.origin_exact_managed)
          && not (starts_with "apps." origin.origin_path))
        origins
    in
    List.filter
      (fun origin -> origin.origin_source <> "packagedDefaults")
      (kept @ apps_origins)

let config_read_layers ~include_layers layers =
  if not include_layers then None
  else
    Some
      (List.filter
         (fun (source, _) -> source <> "packagedDefaults")
         layers
      |> List.map (fun (source, config) ->
             (source, redact_config_otel config)))

let config_read_effective_config config =
  let config = redact_config_otel config in
  match config with
  | J.Object fields ->
      if List.mem_assoc "allow_login_shell" fields then config
      else J.Object (fields @ [ ("allow_login_shell", J.Bool true) ])
  | other -> other

(* read_requirements: empty requirements collapse to None. *)
let config_read_requirements ~is_empty requirements =
  if is_empty then None else Some requirements

(* ---------- provider write preparation / commit ---------- *)

(* prepare_provider_config: selection edit is omitted when
   requirements already pin this provider, rejected when they pin a
   different one, otherwise model_provider is set first; settings
   become model_providers.<id>.<key> Replace edits in order. *)
let prepare_provider_edits ~required_provider ~provider_id ~settings =
  match required_provider with
  | Some required when required <> provider_id ->
      Error
        (write_error Config_requirement_readonly
           (Printf.sprintf
              "Cannot select `%s` because requirements set \
               `model_provider` to `%s`."
              provider_id required))
  | _ ->
      let selection =
        match required_provider with
        | Some _ -> []
        | None -> [ ("model_provider", Some provider_id) ]
      in
      let setting_edits =
        List.map
          (fun (key, value) ->
            (Printf.sprintf "model_providers.%s.%s" provider_id key, value))
          settings
      in
      Ok
        (List.map
           (fun (key_path, value) ->
             (key_path, J.opt_string value, "replace"))
           (selection @ setting_edits))

(* commit_provider_config: an overridden batch write is a
   ConfigLayerReadonly write error carrying the override message. *)
let commit_provider_result = function
  | Some overridden_message ->
      Error (write_error Config_layer_readonly overridden_message)
  | None -> Ok ()

(* ---------- apply_edits gates ---------- *)

(* Only the user config path is writable; expected_version must
   match the active user layer version exactly. *)
let apply_edits_gate ~allowed_path ~provided_path ~paths_match
    ~expected_version ~user_layer_version =
  let provided = Option.value provided_path ~default:allowed_path in
  if not (paths_match allowed_path provided) then
    Error
      (write_error Config_layer_readonly
         "Only writes to the user config are allowed")
  else
    match expected_version with
    | Some expected when expected <> user_layer_version ->
        Error
          (write_error Config_version_conflict
             "Configuration was modified since last read. Fetch latest \
              version and retry.")
    | _ -> Ok provided

(* Strict writes edit the user layer with editing_user_config on so
   a denied setting can be repaired before validation. *)
let editing_user_config_override ~strict_config = strict_config

(* persist_user_edits per-edit legacy gates (non-null values only). *)
let legacy_profile_gate ~segments ~value_is_null =
  if value_is_null then Ok ()
  else
    match segments with
    | [ "profile" ] ->
        Error
          (write_error Config_validation_error
             "`profile` is a legacy config selector and can no longer \
              be written; use `--profile <name>` with \
              `<name>.config.toml` instead")
    | "profiles" :: _ ->
        Error
          (write_error Config_validation_error
             "`profiles` contains legacy config profile tables and can \
              no longer be written; use `--profile <name>` with \
              `<name>.config.toml` instead")
    | _ -> Ok ()

(* A null write to features.network_proxy preserves broker settings
   by writing false instead of clearing, when broker settings exist
   in the working config, or only in the effective config. *)
let network_proxy_null_preserves ~segments ~value_is_null
    ~broker_in_user ~broker_in_user_layer ~broker_in_effective =
  value_is_null
  && (match List.rev segments with
      | "network_proxy" :: _ -> true
      | _ -> false)
  && (broker_in_user
     || ((not broker_in_user_layer) && broker_in_effective))

(* Written-feature tracking for host-policy validation. *)
let written_features_of_edit ~segments ~value =
  match segments with
  | "features" :: feature :: _ -> [ feature ]
  | [ "features" ] -> (
      match value with
      | Some (J.Object fields) -> List.map fst fields
      | _ -> [])
  | _ -> []

(* Host-denied features: strict writes reject any filtered feature;
   non-strict writes reject only features this batch wrote. *)
let denied_feature_gate ~strict_config ~written_features filtered =
  match
    List.find_opt
      (fun key -> strict_config || List.mem key written_features)
      filtered
  with
  | Some key ->
      Error
        (write_error Config_validation_error
           (Printf.sprintf "The host does not allow `features.%s`." key))
  | None -> Ok ()

let invalid_configuration_error err =
  write_error Config_validation_error ("Invalid configuration: " ^ err)

(* hooks.state trusted_hash "declaration/content" splits into
   trusted_hash + trusted_content_hash on persistence; values
   without a slash are left alone. *)
let split_hook_trusted_hash hash =
  match String.index_opt hash '/' with
  | Some i ->
      Some
        ( String.sub hash 0 i,
          String.sub hash (i + 1) (String.length hash - i - 1) )
  | None -> None

(* Write status: any overridden edit makes the whole write
   okOverridden; a missing updated user layer is UserLayerNotFound. *)
let config_write_status ~overridden_present ~user_layer_present =
  if not user_layer_present then
    Error
      (write_error User_layer_not_found
         "user layer not found in updated layers")
  else Ok (if overridden_present then "okOverridden" else "ok")

(* ---------- key paths and merge ---------- *)

(* parse_key_path: dots split unless inside a quoted segment; a
   quote may only open at a segment start; backslash escapes the
   next char inside quotes; bare segments stay permissive. *)
let parse_key_path path =
  let trimmed =
    let n = String.length path in
    let rec first i =
      if i < n && (path.[i] = ' ' || path.[i] = '\t' || path.[i] = '\n')
      then first (i + 1)
      else i
    in
    let rec last i =
      if
        i > 0
        && (path.[i - 1] = ' ' || path.[i - 1] = '\t'
           || path.[i - 1] = '\n')
      then last (i - 1)
      else i
    in
    let a = first 0 and b = last n in
    if b <= a then "" else String.sub path a (b - a)
  in
  if trimmed = "" then Error "keyPath must not be empty"
  else
    let n = String.length path in
    let rec loop i quoted segment segments =
      if i >= n then
        if quoted then Error "unterminated quoted keyPath segment"
        else if segment = "" then
          Error "keyPath segments must not be empty"
        else Ok (List.rev (segment :: segments))
      else
        match path.[i] with
        | '"' when segment = "" && not quoted ->
            loop (i + 1) true segment segments
        | '"' when quoted -> loop (i + 1) false segment segments
        | '\\' when quoted ->
            if i + 1 >= n then Error "unterminated escape in keyPath"
            else
              loop (i + 2) quoted
                (segment ^ String.make 1 path.[i + 1])
                segments
        | '.' when not quoted ->
            if segment = "" then
              Error "keyPath segments must not be empty"
            else loop (i + 1) quoted "" (segment :: segments)
        | '"' -> Error "invalid quoted keyPath segment"
        | c -> loop (i + 1) quoted (segment ^ String.make 1 c) segments
    in
    loop 0 false "" []

(* writable_key_path: parse, then exact-managed paths are readonly. *)
let writable_key_path ~exact_requirement key_path =
  match parse_key_path key_path with
  | Error message -> Error (write_error Config_validation_error message)
  | Ok segments -> (
      match exact_requirement segments with
      | Some field ->
          Error
            (write_error Config_requirement_readonly
               (Printf.sprintf
                  "`%s` is managed by requirements and cannot be changed"
                  field))
      | None -> Ok segments)

(* parse_value: JSON null clears; anything else must convert. *)
let parse_value = function
  | J.Null -> Ok None
  | value -> Ok (Some value)

let rec value_at_path root segments =
  match segments with
  | [] -> Some root
  | segment :: rest -> (
      match root with
      | J.Object fields -> (
          match List.assoc_opt segment fields with
          | Some next -> value_at_path next rest
          | None -> None)
      | J.Array items -> (
          match int_of_string_opt segment with
          | Some idx when idx >= 0 && idx < List.length items ->
              value_at_path (List.nth items idx) rest
          | _ -> None)
      | _ -> None)

let rec sparse_overlay segments value =
  match segments with
  | [] -> value
  | segment :: rest -> J.Object [ (segment, sparse_overlay rest value) ]

(* merge_toml_values: tables merge recursively, anything else is
   replaced by the overlay value. *)
let rec merge_values root overlay =
  match (root, overlay) with
  | J.Object root_fields, J.Object overlay_fields ->
      let merged =
        List.fold_left
          (fun fields (key, overlay_value) ->
            match List.assoc_opt key fields with
            | Some existing ->
                (key, merge_values existing overlay_value)
                :: List.remove_assoc key fields
            | None -> (key, overlay_value) :: fields)
          root_fields overlay_fields
      in
      (* Preserve root field order, append new overlay keys. *)
      let ordered =
        List.map
          (fun (key, _) -> (key, List.assoc key merged))
          root_fields
        @ List.filter_map
            (fun (key, _) ->
              if List.mem_assoc key root_fields then None
              else Some (key, List.assoc key merged))
            overlay_fields
      in
      J.Object ordered
  | _, overlay -> overlay

let clear_path root segments =
  match List.rev segments with
  | [] -> Error "keyPath must not be empty"
  | last :: rev_parents ->
      let parents = List.rev rev_parents in
      let rec clear current = function
        | [] -> (
            match current with
            | J.Object fields ->
                if List.mem_assoc last fields then
                  (J.Object (List.remove_assoc last fields), true)
                else (current, false)
            | _ -> (current, false))
        | segment :: rest -> (
            match current with
            | J.Object fields -> (
                match List.assoc_opt segment fields with
                | Some next ->
                    let next', changed = clear next rest in
                    ( J.Object
                        (List.map
                           (fun (key, value) ->
                             if key = segment then (key, next')
                             else (key, value))
                           fields),
                      changed )
                | None -> (current, false))
            | _ -> (current, false))
      in
      Ok (clear root parents)

(* Structured features are features.<name> (depth 2), or
   profiles.<p>.features.<name> (depth 4), for known structured
   feature names supplied by the caller. *)
let structured_feature_depth ~is_structured segments =
  let depth =
    match segments with
    | "profiles" :: _ :: _ :: _ :: _ -> Some 4
    | _ :: _ :: _ -> Some 2
    | _ -> None
  in
  match depth with
  | Some depth
    when is_structured
           (List.filteri (fun i _ -> i < depth) segments) ->
      Some depth
  | _ -> None

let credential_providers_path segments =
  match segments with
  | "features" :: "network_proxy" :: "credentials" :: _ ->
      Some [ "features"; "network_proxy"; "credentials" ]
  | _ -> None

(* apply_merge: null clears; structured-feature representation
   switches and upserts into tables / credential providers /
   shell-environment representation switches merge a sparse
   overlay; otherwise the leaf is set, creating table parents and
   replacing non-table parents.  Returns (root, changed). *)
let apply_merge ~is_structured ~shell_env_switch root segments value
    strategy =
  match value with
  | None -> clear_path root segments
  | Some value -> (
      match List.rev segments with
      | [] -> Error "keyPath must not be empty"
      | last :: rev_parents ->
          let parents = List.rev rev_parents in
          let preserves_structured =
            match structured_feature_depth ~is_structured segments with
            | Some depth -> (
                let prefix =
                  List.filteri (fun i _ -> i < depth) segments
                in
                match value_at_path root prefix with
                | Some (J.Bool _) ->
                    List.length segments > depth
                    || (match value with J.Object _ -> true | _ -> false)
                | Some (J.Object _) ->
                    List.length segments = depth
                    && (match value with J.Bool _ -> true | _ -> false)
                | _ -> false)
            | None -> false
          in
          let upsert_merge =
            strategy = "upsert"
            && (credential_providers_path segments <> None
               || shell_env_switch root segments value
               || (match (value_at_path root segments, value) with
                   | Some (J.Object _), J.Object _ -> true
                   | _ -> false))
          in
          if preserves_structured || upsert_merge then
            Ok (merge_values root (sparse_overlay segments value), true)
          else
            let rec set current = function
              | [] -> (
                  match current with
                  | J.Object fields ->
                      let changed =
                        match List.assoc_opt last fields with
                        | Some existing -> existing <> value
                        | None -> true
                      in
                      ( J.Object
                          (List.remove_assoc last fields
                          @ [ (last, value) ]),
                        changed )
                  | _ -> (current, false))
              | segment :: rest ->
                  let fields =
                    match current with
                    | J.Object fields -> fields
                    | _ -> []
                  in
                  let next =
                    Option.value (List.assoc_opt segment fields)
                      ~default:(J.Object [])
                  in
                  let next', changed = set next rest in
                  ( J.Object
                      (List.remove_assoc segment fields
                      @ [ (segment, next') ]),
                    changed )
            in
            (* Non-table root parent is replaced by a table upstream;
               a non-table leaf parent errors.  The recursive set
               above models the replacement; leaf-parent shape is
               checked here for the error arm. *)
            let parent_value = value_at_path root parents in
            (match parent_value with
             | Some (J.Object _) | None -> Ok (set root parents)
             | Some _ ->
                 if parents = [] then
                   Error "cannot set value on non-table parent"
                 else Ok (set root parents)))

(* validate_config: approval_policy = "untrusted" is rejected. *)
let validate_config config =
  match value_at_path config [ "approval_policy" ] with
  | Some (J.String "untrusted") ->
      Error
        "approval_policy = \"untrusted\" is no longer supported; remove \
         this setting"
  | _ -> Ok ()

(* ---------- override metadata ---------- *)

let override_message = function
  | `Packaged_defaults file ->
      "Overridden by packaged defaults: " ^ file
  | `Mdm domain -> "Overridden by managed policy (MDM): " ^ domain
  | `System file -> "Overridden by managed config (system): " ^ file
  | `Enterprise_managed name ->
      "Overridden by enterprise-managed config: " ^ name
  | `Project folder ->
      "Overridden by project config: " ^ folder ^ "/config.toml"
  | `Session_flags -> "Overridden by session flags"
  | `User file -> "Overridden by user config: " ^ file
  | `Legacy_managed_file file ->
      "Overridden by legacy managed_config.toml: " ^ file
  | `Legacy_managed_mdm ->
      "Overridden by legacy managed configuration from MDM"

(* compute_override_metadata decision: no metadata when user and
   effective values agree (including both absent), or when the
   effective layer does not outrank the user layer. *)
let override_metadata_decide ~user_value ~effective_value
    ~overriding_precedence ~user_precedence =
  if user_value <> None && user_value = effective_value then None
  else if user_value = None && effective_value = None then None
  else
    match overriding_precedence with
    | None -> None
    | Some precedence ->
        if precedence <= user_precedence then None else Some ()

(* first_overridden_edit scans edits in order. *)
let first_overridden_edit edits compute =
  List.find_map compute edits

(* ---------- config_processor.rs ---------- *)

let background_paginated_rollout_migration_feature =
  "background_paginated_rollout_migration"

let supported_experimental_feature_enablement =
  [
    "api_key_cyber_access_programs"; "api_key_model_discovery";
    "auth_elicitation"; background_paginated_rollout_migration_feature;
    "codex_apps_mcp_2026_07_28"; "daybreak_program_propagation";
    "mcp_2026_07_28"; "mcp_connection_sharing"; "mcp_lazy_stdio_startup";
    "mcp_shared_repl_cwd"; "memories"; "mentions_v2";
    "realtime_frames_local"; "remote_control"; "remote_plugin";
    "chatgpt_account_switching"; "tool_suggest";
    "truncate_mcp_arguments"; "windows_sandbox_service";
  ]

(* read: supported experimental features are materialized into
   config.features (replacing a non-object features value), unknown
   feature keys are skipped. *)
let config_read_materialize_features config ~known_feature
    ~feature_enabled =
  let fields =
    match config with J.Object fields -> fields | _ -> []
  in
  let existing =
    match List.assoc_opt "features" fields with
    | Some (J.Object feature_fields) -> feature_fields
    | _ -> []
  in
  let materialized =
    List.fold_left
      (fun acc key ->
        if known_feature key then
          (key, J.Bool (feature_enabled key))
          :: List.remove_assoc key acc
        else acc)
      existing supported_experimental_feature_enablement
  in
  let ordered =
    List.filter_map
      (fun key ->
        match List.assoc_opt key materialized with
        | Some value -> Some (key, value)
        | None -> None)
      supported_experimental_feature_enablement
    @ List.filter
        (fun (key, _) ->
          not (List.mem key supported_experimental_feature_enablement))
        materialized
  in
  J.Object
    (List.remove_assoc "features" fields
    @ [ ("features", J.Object ordered) ])

(* read error precedence: layer read/decoding errors are reported
   before full-config validation errors. *)
let config_read_error_precedence ~full_config_error ~layer_error =
  match (full_config_error, layer_error) with
  | None, _ -> None
  | Some _, Some layer -> Some layer
  | Some full, None -> Some full

let config_requirements_read_response requirements =
  J.Object
    [
      ("supportsIndependentSpeedModes", J.Bool true);
      ( "requirements",
        Option.value requirements ~default:J.Null );
    ]

(* batch_write: session-default-only batches (non-empty, every edit
   a session default key) skip cache clearing and user reload. *)
let session_default_keys =
  [
    "model"; "model_reasoning_effort"; "plan_mode_reasoning_effort";
    "service_tier"; "personality";
  ]

let batch_write_reload_decide ~edit_key_paths ~reload_user_config =
  let session_defaults_only =
    edit_key_paths <> []
    && List.for_all
         (fun key -> List.mem key session_default_keys)
         edit_key_paths
  in
  if session_defaults_only then (false, false)
  else (true, reload_user_config)

(* model_provider_default_set invalidates the catalog only on an
   Ok (not okOverridden) status; config_write invalidates only the
   written provider when it is current. *)
let provider_default_set_invalidates status = status = "ok"

(* set_experimental_feature_enablement: unknown/unsupported keys are
   dropped (and reported), an empty remainder short-circuits before
   any config load, background migration starts only on an
   off-to-on transition that survives enablement, and the reload
   scope is All iff something changed. *)
let experimental_enablement_filter ~canonical_known enablement =
  let kept, invalid =
    List.partition
      (fun (key, _) ->
        canonical_known key
        && List.mem key supported_experimental_feature_enablement)
      enablement
  in
  (kept, List.map fst invalid)

let experimental_enablement_decide ~enablement ~changed
    ~migration_requested_on ~migration_was_enabled
    ~migration_now_enabled =
  if enablement = [] then `Short_circuit
  else
    `Apply
      ( (if changed then "all" else "unapplied"),
        migration_requested_on && not migration_was_enabled
        && migration_now_enabled )

(* Saved-account policy follows the requested value AND the
   effective feature state after enablement. *)
let saved_account_policy_enabled ~requested ~feature_enabled =
  requested && feature_enabled

(* reload_config state machine: an incomplete previous reload
   forces scope All; All bumps the generation; completion is
   marked only after thread reload + guardian refresh. *)
type reload_state = {
  mutable reload_generation : int;
  mutable reload_completed : bool;
  mutable guardian_refresh_pending : bool;
}

let reload_begin state scope =
  let scope = if state.reload_completed then scope else "all" in
  if scope = "all" then
    state.reload_generation <- state.reload_generation + 1;
  state.reload_completed <- false;
  (state.reload_generation, scope)

let reload_finish state = state.reload_completed <- true

(* refresh_guardian_policy: Unapplied scope with nothing pending is
   a no-op; otherwise pending is set before the attempt and cleared
   only on success (cancellation/failure leave the retry). *)
let guardian_refresh_decide state scope =
  if scope = "unapplied" && not state.guardian_refresh_pending then
    `Skip
  else (
    state.guardian_refresh_pending <- true;
    `Attempt)

let guardian_refresh_outcome state = function
  | Ok () -> state.guardian_refresh_pending <- false
  | Error _ -> ()

(* reload_thread_configs Unapplied probe: retry in full iff some
   current thread still carries a stale user-config generation. *)
let reload_unapplied_needs_retry ~generation threads =
  List.exists
    (fun (thread_generation, registration_current) ->
      thread_generation <> generation && registration_current)
    threads

(* Per-thread refresh: at most 4 attempts; Published without MCP
   promotion finishes, Published with promotion loops once more to
   observe the promoted state, Stale retries, Rejected stops;
   exhausting attempts disables enterprise MCP. *)
let reload_thread_attempt_decide ~attempt ~promote_mcp outcome =
  match outcome with
  | `Published when not promote_mcp -> `Done
  | `Published -> if attempt = 3 then `Disable_ema else `Retry
  | `Stale -> if attempt = 3 then `Disable_ema else `Retry
  | `Rejected -> `Stop

let reload_promote_mcp ~mcp_servers_changed ~plugins_changed
    ~feature_requirements_changed =
  mcp_servers_changed || plugins_changed || feature_requirements_changed

(* A failed layer rebuild disables enterprise MCP on every loaded
   thread and still reports scope All to guardian refresh. *)
let reload_layer_failure_scope = "all"

(* ---------- requirements mapping ---------- *)

(* map_requirements_to_api: no requirements plus the default
   [api, chatgpt] login methods collapses to None; any other login
   restriction materializes a requirements object. *)
let requirements_present ~has_requirements ~allowed_login_methods =
  has_requirements
  || allowed_login_methods <> [ "api"; "chatgpt" ]

(* Network requirements prefer permissions.network over the legacy
   top-level network table. *)
let requirements_network_source ~permissions_network ~legacy_network =
  match permissions_network with
  | Some _ -> `Permissions
  | None -> if legacy_network then `Legacy else `Absent

let map_allow_deny = function "allow" -> "allow" | _ -> "deny"

let map_sandbox_mode_requirement = function
  | "readOnly" -> Some "read-only"
  | "workspaceWrite" -> Some "workspace-write"
  | "dangerFullAccess" -> Some "danger-full-access"
  | "externalSandbox" -> None
  | _ -> None

let map_residency_requirement = function "us" -> Some "us" | _ -> None

let map_windows_sandbox_implementation = function
  | "elevated" -> "elevated"
  | _ -> "unelevated"

let map_cli_auth_credentials_store mode = mode

(* allowed_web_search_modes always gains Disabled if absent. *)
let normalize_allowed_web_search_modes modes =
  if List.mem "disabled" modes then modes else modes @ [ "disabled" ]

let hook_event_names =
  [
    "preModelRequest"; "postModelRequest"; "preToolUse";
    "permissionRequest"; "postToolUse"; "preCompact"; "postCompact";
    "sessionStart"; "sessionEnd"; "userPromptSubmit"; "subagentStart";
    "subagentStop"; "stop"; "interrupt";
  ]

(* Hook handler mapping: command/mcpTool carry their fields with
   on_failure mapped continue/block; prompt/agent are unit. *)
let map_hook_handler = function
  | `Command fields -> ("command", fields)
  | `Mcp_tool fields -> ("mcpTool", fields)
  | `Prompt -> ("prompt", [])
  | `Agent -> ("agent", [])

let map_hook_failure_policy = function
  | "block" -> "block"
  | _ -> "continue"

let map_browser_access_approval_lifetime = function
  | "thread" -> "thread"
  | _ -> "turn"

(* Network requirements: derived allowed/denied domain lists and
   the non-empty allow-unix-sockets list ride alongside raw entries. *)
let network_allow_unix_sockets entries =
  if entries = [] then None else Some entries

(* map_error: write errors become invalid_request with
   config_write_error_code data; everything else is internal. *)
let map_config_error err =
  match config_manager_write_error_code err with
  | Some code ->
      J.Object
        [
          ("code", J.int E.invalid_request_error_code);
          ("message", J.String (config_manager_error_message err));
          ( "data",
            J.Object
              [
                ( "config_write_error_code",
                  J.String (config_write_error_code_wire code) );
              ] );
        ]
  | None -> E.internal_error (config_manager_error_message err)

let load_latest_config_error err =
  E.internal_error
    ("failed to resolve feature override precedence: " ^ err)

let feature_enablement_update_error =
  E.internal_error "failed to update feature enablement"
