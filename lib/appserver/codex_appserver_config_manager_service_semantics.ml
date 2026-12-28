(* Completeness deepening round 24 (appserver line): executable
   config-manager service semantics for the 50 blocked
   config_manager_service_tests.rs census entries (49 converted;
   the macOS managed-preferences entry stays blocked on platform).
   Layer stack merge/origins, exact-managed requirements projection
   and readonly gates, path-sensitive merge rules, document
   formatting preservation, credential-provider remapping
   validation, model-provider list/write editability, auth-policy
   snapshot, search-mcp/psp decisions, thread-refresh and
   permission-reload layer composition.  TOML values ride as
   Codex_json values.  Live filesystem/cloud-bundle/auth-manager
   backends remain pending; ococ overlap registered only. *)
module J = Codex_json
module S = Codex_appserver_config_service_processor_semantics
let transcribed_modules =
  [
    ("app-server/src/config_manager.rs", 1230);
    ("app-server/src/config_manager_service.rs", 1148);
    ("app-server/src/config_manager_service_credential_edits.rs", 296);
    ("app-server/src/config_manager_service_model_providers.rs", 294);
    ("app-server/src/config_manager_service_provider_setup.rs", 87);
    ("app-server/src/config_manager_service_provider_write.rs", 291);
  ]
(* ---------- small helpers ---------- *)
let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix
let contains_substring haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec loop i =
    i + n <= m && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0
(* Unicode-aware lowercase for the case-insensitive key tables
   (shell filters, permission domains): ASCII plus Cyrillic, which
   the upstream cases exercise. *)
let lower_key s =
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  while !i < String.length s do
    let c = Char.code s.[!i] in
    if c < 0x80 then begin
      Buffer.add_char buf (Char.lowercase_ascii s.[!i]);
      incr i
    end
    else if c = 0xD0 && !i + 1 < String.length s then begin
      let d = Char.code s.[!i + 1] in
      if d >= 0x90 && d <= 0xAF then begin
        (* А..Я -> а..я *)
        Buffer.add_char buf (Char.chr 0xD0);
        Buffer.add_char buf (Char.chr (d + 0x20))
      end
      else if d = 0x81 then begin
        Buffer.add_char buf (Char.chr 0xD1);
        Buffer.add_char buf (Char.chr 0x91)
      end
      else begin
        Buffer.add_char buf s.[!i];
        Buffer.add_char buf s.[!i + 1]
      end;
      i := !i + 2
    end
    else if c = 0xD1 && !i + 1 < String.length s then begin
      let d = Char.code s.[!i + 1] in
      if d >= 0x80 && d <= 0x8F then begin
        Buffer.add_char buf (Char.chr 0xD1);
        Buffer.add_char buf (Char.chr (d + 0x10))
      end
      else begin
        Buffer.add_char buf s.[!i];
        Buffer.add_char buf s.[!i + 1]
      end;
      i := !i + 2
    end
    else begin
      Buffer.add_char buf s.[!i];
      incr i
    end
  done;
  Buffer.contents buf
let value_at = S.value_at_path
let rec set_at_path root segments value =
  match segments with
  | [] -> value
  | segment :: rest ->
      let fields = match root with J.Object f -> f | _ -> [] in
      let next =
        Option.value (List.assoc_opt segment fields) ~default:(J.Object [])
      in
      let next' = set_at_path next rest value in
      let rec replace = function
        | [] -> [ (segment, next') ]
        | (key, _) :: tail when key = segment -> (key, next') :: tail
        | head :: tail -> head :: replace tail
      in
      J.Object (replace fields)
let clear_at_path root segments =
  match S.clear_path root segments with
  | Ok (config, _) -> config
  | Error _ -> root
let object_fields = function J.Object fields -> fields | _ -> []
let remove_key config key =
  J.Object (List.remove_assoc key (object_fields config))
(* ---------- layer stack ---------- *)
type layer_source =
  | Packaged_defaults of string
  | System of string
  | User of string * string option (* file, profile *)
  | Project of string
  | Session_flags
  | Legacy_managed_file of string
  | Legacy_managed_mdm
  | Enterprise_managed of string
let precedence = function
  | Packaged_defaults _ -> 0
  | System _ -> 1
  | User _ -> 2
  | Project _ -> 3
  | Session_flags -> 4
  | Legacy_managed_file _ | Legacy_managed_mdm -> 5
  | Enterprise_managed _ -> 6
let source_name = function
  | Packaged_defaults _ -> "packagedDefaults"
  | System _ -> "system"
  | User _ -> "user"
  | Project _ -> "project"
  | Session_flags -> "sessionFlags"
  | Legacy_managed_file _ -> "legacyManagedConfigTomlFromFile"
  | Legacy_managed_mdm -> "legacyManagedConfigTomlFromMdm"
  | Enterprise_managed _ -> "enterpriseManaged"
type layer = { source : layer_source; config : J.t; disabled : bool }
let make_layer source config = { source; config; disabled = false }
let disabled_layer source config = { source; config; disabled = true }
let structured_features =
  [
    "code_mode";
    "guardianv2";
    "guardianv3";
    "multi_agent_v2";
    "network_proxy";
    "send_message_to_user_async";
    "sleep_tool";
    "runtime_agent_instances";
  ]
let is_structured_feature name = List.mem name structured_features
(* merge_toml_values with structured-feature representation
   merging: a boolean overlay on a feature table sets only
   [enabled]; a table overlay on a boolean keeps it as [enabled]. *)
let rec merge_config root overlay = merge_at [] root overlay
and merge_at path root overlay =
  match (root, overlay) with
  | J.Object root_fields, J.Object overlay_fields ->
      let root_fields =
        if path = [ "features"; "network_proxy"; "credentials" ] then
          List.fold_left
            (fun fields (provider_id, provider) ->
              match value_at provider [ "env" ] with
              | None -> fields
              | Some _ ->
                  let overlay_sources =
                    match value_at provider [ "env" ] with
                    | Some (J.Array items) ->
                        List.filter_map
                          (function J.String s -> Some s | _ -> None)
                          items
                    | _ -> []
                  in
                  List.filter
                    (fun (existing_id, existing) ->
                      existing_id = provider_id
                      ||
                      let existing_sources =
                        let source_provider =
                          match List.assoc_opt existing_id overlay_fields with
                          | Some overlay_provider
                            when value_at overlay_provider [ "env" ] <> None ->
                              overlay_provider
                          | _ -> existing
                        in
                        match value_at source_provider [ "env" ] with
                        | Some (J.Array items) ->
                            List.filter_map
                              (function J.String s -> Some s | _ -> None)
                              items
                        | _ -> []
                      in
                      not
                        (List.exists
                           (fun s -> List.mem s overlay_sources)
                           existing_sources))
                    fields)
            root_fields overlay_fields
        else root_fields
      in
      let merged =
        List.fold_left
          (fun fields (key, overlay_value) ->
            match List.assoc_opt key fields with
            | Some existing ->
                let value = merge_at (path @ [ key ]) existing overlay_value in
                List.map
                  (fun (k, v) -> if k = key then (k, value) else (k, v))
                  fields
            | None -> fields @ [ (key, overlay_value) ])
          root_fields overlay_fields
      in
      J.Object merged
  | J.Object fields, J.Bool enabled
    when (match path with
          | [ "features"; name ] -> is_structured_feature name
          | _ -> false) ->
      set_at_path (J.Object fields) [ "enabled" ] (J.Bool enabled)
  | J.Bool enabled, J.Object fields
    when (match path with
          | [ "features"; name ] -> is_structured_feature name
          | _ -> false) ->
      if List.mem_assoc "enabled" fields then J.Object fields
      else J.Object (("enabled", J.Bool enabled) :: fields)
  | _, overlay -> overlay
let effective_config layers_low_to_high =
  List.fold_left
    (fun acc layer ->
      if layer.disabled then acc else merge_config acc layer.config)
    (J.Object []) layers_low_to_high
(* Origin of a path: highest layer defining it; a managed feature
   boolean owns the toggle and every sub-path of the feature. *)
let origin_for layers_low_to_high segments =
  let feature_bool_owner = function
    | "features" :: name :: _ :: _ when is_structured_feature name ->
        Some [ "features"; name ]
    | [ "features"; name; _ ] when is_structured_feature name ->
        Some [ "features"; name ]
    | _ -> None
  in
  List.rev layers_low_to_high
  |> List.find_map (fun (layer : layer) ->
         if layer.disabled then None
         else if value_at layer.config segments <> None then
           Some layer.source
         else
           match feature_bool_owner segments with
           | Some prefix -> (
               match value_at layer.config prefix with
               | Some (J.Bool _) -> Some layer.source
               | _ -> None)
           | None -> None)
let rec leaf_paths prefix = function
  | J.Object fields ->
      List.concat_map
        (fun (key, value) -> leaf_paths (prefix @ [ key ]) value)
        fields
  | _ -> [ prefix ]
let path_string segments = String.concat "." segments
(* ---------- requirements / exact-managed ---------- *)
type requirements = {
  toml : J.t; (* enterprise requirements TOML as JSON *)
  exact_paths : string list list;
  feature_requirements : (string * bool) list;
}
let empty_requirements =
  { toml = J.Object []; exact_paths = []; feature_requirements = [] }
let is_prefix prefix segments =
  let rec loop a b =
    match (a, b) with
    | [], _ -> true
    | x :: xs, y :: ys -> x = y && loop xs ys
    | _ -> false
  in
  loop prefix segments
let comparable a b = is_prefix a b || is_prefix b a
(* Exact-managed leaf paths: declared exact paths, every leaf under
   requirements [otel], and desktop storage leaves projected from
   [application.storage]. *)
let exact_managed_leaves req =
  let otel_leaves =
    match value_at req.toml [ "otel" ] with
    | Some otel -> leaf_paths [ "otel" ] otel
    | None -> []
  in
  let storage_leaves =
    match value_at req.toml [ "application"; "storage" ] with
    | Some (J.Object fields) ->
        List.map
          (fun (key, _) ->
            let desktop_key =
              match key with
              | "default_project_parent" -> "defaultProjectParent"
              | "projectless_workspace_root" -> "projectlessWorkspaceRoot"
              | other -> other
            in
            [ "desktop"; desktop_key ])
          fields
    | _ -> []
  in
  req.exact_paths @ otel_leaves @ storage_leaves
let exact_managed_field req segments =
  List.find_opt (fun leaf -> comparable leaf segments)
    (exact_managed_leaves req)
  |> Option.map path_string
(* Project requirements into the effective config: exact values and
   otel leaves override, desktop storage is renamed. *)
let project_requirements req effective =
  let with_otel =
    match value_at req.toml [ "otel" ] with
    | Some otel ->
        let current =
          Option.value (value_at effective [ "otel" ]) ~default:(J.Object [])
        in
        set_at_path effective [ "otel" ] (merge_config current otel)
    | None -> effective
  in
  let with_exact =
    List.fold_left
      (fun acc path ->
        match value_at req.toml path with
        | Some value -> set_at_path acc path value
        | None -> acc)
      with_otel req.exact_paths
  in
  let with_features =
    List.fold_left
      (fun acc (name, enabled) ->
        let current = value_at acc [ "features"; name ] in
        let value =
          match current with
          | Some (J.Object _) ->
              set_at_path (Option.get current) [ "enabled" ] (J.Bool enabled)
          | _ -> J.Bool enabled
        in
        set_at_path acc [ "features"; name ] value)
      with_exact req.feature_requirements
  in
  match value_at req.toml [ "application"; "storage" ] with
  | Some (J.Object fields) ->
      List.fold_left
        (fun acc (key, value) ->
          let desktop_key =
            match key with
            | "default_project_parent" -> "defaultProjectParent"
            | "projectless_workspace_root" -> "projectlessWorkspaceRoot"
            | other -> other
          in
          set_at_path acc [ "desktop"; desktop_key ] value)
        with_features fields
  | _ -> with_features
(* Otel read materialization: known optional fields appear as null
   when unset (tool_result included). *)
let materialize_otel config =
  match value_at config [ "otel" ] with
  | Some (J.Object fields) ->
      let defaults =
        [
          "log_sse_deltas";
          "log_agent_responses";
          "log_guardian_assessments";
          "trace_exporter";
          "metrics_exporter";
          "tool_result";
        ]
      in
      let filled =
        List.fold_left
          (fun fields key ->
            if List.mem_assoc key fields then fields
            else fields @ [ (key, J.Null) ])
          fields defaults
      in
      set_at_path config [ "otel" ] (J.Object filled)
  | _ -> config
type read_response = {
  config : J.t;
  origins : (string * layer_source) list;
  layers : (layer_source * J.t) list; (* high to low *)
}
let read_layers ~layers_low_to_high ~requirements:req ~include_layers =
  let effective =
    project_requirements req (effective_config layers_low_to_high)
  in
  let config =
    S.config_read_effective_config (materialize_otel effective)
  in
  let exact = exact_managed_leaves req in
  let feature_paths =
    match value_at effective [ "features" ] with
    | Some (J.Object fields) ->
        List.filter_map
          (fun (name, _) ->
            if is_structured_feature name then Some [ "features"; name ]
            else None)
          fields
    | _ -> []
  in
  let origins =
    (feature_paths @ leaf_paths [] effective)
    |> List.filter (fun path ->
           not (List.exists (fun leaf -> comparable leaf path) exact))
    |> List.filter_map (fun path ->
           match origin_for layers_low_to_high path with
           | Some (Packaged_defaults _) -> None
           | Some source -> Some (path_string path, source)
           | None -> None)
  in
  let layers =
    if not include_layers then []
    else
      List.rev layers_low_to_high
      |> List.filter (fun (layer : layer) ->
             match layer.source with Packaged_defaults _ -> false | _ -> true)
      |> List.map (fun (layer : layer) ->
             (layer.source, S.redact_config_otel layer.config))
  in
  { config; origins; layers }
(* ---------- path-sensitive merge rules ---------- *)
type merge_strategy = Upsert | Replace
let strategy_of_string = function "upsert" -> Upsert | _ -> Replace
let case_insensitive_table_path = function
  | [ "shell_environment_policy"; "filters" ] -> true
  | "permissions" :: _ :: [ "network"; "domains" ] -> true
  | _ -> false
let is_case_insensitive_leaf = function
  | [ "shell_environment_policy"; "filters"; _ ] -> true
  | "permissions" :: _ :: [ "network"; "domains"; _ ] -> true
  | _ -> false
(* Set/clear a key in a table matching case-insensitively,
   preserving the existing key spelling. *)
let set_case_insensitive table key value =
  let fields = object_fields table in
  let lowered = lower_key key in
  match
    List.find_opt (fun (k, _) -> lower_key k = lowered) fields
  with
  | Some (existing, _) -> (
      match value with
      | None -> J.Object (List.remove_assoc existing fields)
      | Some v ->
          J.Object
            (List.map
               (fun (k, old) -> if k = existing then (k, v) else (k, old))
               fields))
  | None -> (
      match value with
      | None -> table
      | Some v -> J.Object (fields @ [ (key, v) ]))
let merge_case_insensitive table overlay =
  List.fold_left
    (fun acc (key, value) -> set_case_insensitive acc key (Some value))
    table (object_fields overlay)
let duplicate_case_variant_keys table =
  let keys = List.map (fun (k, _) -> lower_key k) (object_fields table) in
  List.exists
    (fun key -> List.length (List.filter (( = ) key) keys) > 1)
    keys
let broker_settings_present config =
  match value_at config [ "features"; "network_proxy" ] with
  | Some (J.Object fields) ->
      List.mem_assoc "credential_broker" fields
      || List.mem_assoc "credentials" fields
  | _ -> false
(* Apply one edit to a config value with upstream path-sensitive
   rules.  [effective] is consulted only for the network-proxy
   broker-preservation rule. *)
let apply_edit ~effective config segments value strategy =
  let set_leaf config segments value =
    match List.rev segments with
    | [] -> config
    | last :: rev_parents ->
        let parents = List.rev rev_parents in
        if is_case_insensitive_leaf segments then
          let table =
            Option.value (value_at config parents) ~default:(J.Object [])
          in
          set_at_path config parents
            (set_case_insensitive table last value)
        else
          match value with
          | None -> clear_at_path config segments
          | Some v -> set_at_path config segments v
  in
  (* shell-environment representation switches *)
  let shell_switch config =
    match segments with
    | [ "shell_environment_policy" ] -> (
        match value with
        | Some (J.Object fields) ->
            let policy =
              Option.value
                (value_at config [ "shell_environment_policy" ])
                ~default:(J.Object [])
            in
            let policy =
              if List.mem_assoc "filters" fields then
                policy |> (fun p -> remove_key p "exclude")
                |> fun p -> remove_key p "include_only"
              else if
                List.mem_assoc "exclude" fields
                || List.mem_assoc "include_only" fields
              then remove_key policy "filters"
              else policy
            in
            let merged =
              List.fold_left
                (fun acc (key, v) ->
                  if key = "filters" then
                    set_at_path acc [ "filters" ]
                      (merge_case_insensitive
                         (Option.value (value_at acc [ "filters" ])
                            ~default:(J.Object []))
                         v)
                  else set_at_path acc [ key ] v)
                policy fields
            in
            Some (set_at_path config [ "shell_environment_policy" ] merged)
        | _ -> None)
    | [ "shell_environment_policy"; "filters" ] -> (
        match value with
        | Some (J.Object _) ->
            let policy =
              Option.value
                (value_at config [ "shell_environment_policy" ])
                ~default:(J.Object [])
            in
            let policy =
              policy |> (fun p -> remove_key p "exclude")
              |> fun p -> remove_key p "include_only"
            in
            let filters =
              if strategy = Replace then Option.get value
              else
                merge_case_insensitive
                  (Option.value (value_at policy [ "filters" ])
                     ~default:(J.Object []))
                  (Option.get value)
            in
            Some
              (set_at_path config [ "shell_environment_policy" ]
                 (set_at_path policy [ "filters" ] filters))
        | _ -> None)
    | [ "shell_environment_policy"; ("exclude" | "include_only") ] -> (
        match value with
        | Some v ->
            let policy =
              Option.value
                (value_at config [ "shell_environment_policy" ])
                ~default:(J.Object [])
            in
            let policy = remove_key policy "filters" in
            Some
              (set_at_path config [ "shell_environment_policy" ]
                 (set_at_path policy [ List.nth segments 1 ] v))
        | None -> None)
    | [ "shell_environment_policy"; "filters"; _ ] ->
        let policy =
          Option.value
            (value_at config [ "shell_environment_policy" ])
            ~default:(J.Object [])
        in
        let policy =
          policy |> (fun p -> remove_key p "exclude")
          |> fun p -> remove_key p "include_only"
        in
        let config =
          set_at_path config [ "shell_environment_policy" ] policy
        in
        Some (set_leaf config segments value)
    | _ -> None
  in
  match shell_switch config with
  | Some result -> result
  | None -> (
      match segments with
      | [ "memories" ] -> (
          match value with
          | Some (J.Object fields) ->
              let memories =
                Option.value (value_at config [ "memories" ])
                  ~default:(J.Object [])
              in
              let memories =
                if List.mem_assoc "disable_on_external_context" fields then
                  remove_key memories "no_memories_if_mcp_or_web_search"
                else memories
              in
              let merged =
                if strategy = Upsert then
                  merge_config memories (J.Object fields)
                else J.Object fields
              in
              set_at_path config [ "memories" ] merged
          | _ -> set_leaf config segments value)
      | [ "features"; name ] when is_structured_feature name -> (
          let current = value_at config segments in
          match (value, current) with
          | None, _ ->
              if
                name = "network_proxy"
                && (broker_settings_present config
                   || (value_at config [ "features"; "network_proxy" ]
                       = None
                      &&
                      match
                        value_at effective
                          [ "features"; "network_proxy" ]
                      with
                      | Some (J.Object fields) ->
                          List.exists
                            (fun (k, _) -> k <> "enabled")
                            fields
                      | _ -> false))
              then
                (* preserve broker settings: write enabled=false *)
                match current with
                | Some (J.Object _) ->
                    set_at_path config
                      [ "features"; name; "enabled" ] (J.Bool false)
                | _ ->
                    set_at_path config segments (J.Bool false)
              else clear_at_path config segments
          | Some (J.Bool enabled), Some (J.Object _) ->
              set_at_path config
                [ "features"; name; "enabled" ] (J.Bool enabled)
          | Some (J.Object fields), Some (J.Bool enabled) ->
              let table =
                if List.mem_assoc "enabled" fields then J.Object fields
                else J.Object (("enabled", J.Bool enabled) :: fields)
              in
              set_at_path config segments table
          | Some (J.Object fields), Some (J.Object _) ->
              if strategy = Upsert then
                set_at_path config segments
                  (merge_config (Option.get current) (J.Object fields))
              else set_at_path config segments (J.Object fields)
          | Some v, _ -> set_at_path config segments v)
      | "features" :: name :: _ :: _ when is_structured_feature name -> (
          match value_at config [ "features"; name ] with
          | Some (J.Bool enabled) ->
              let config =
                set_at_path config [ "features"; name ]
                  (J.Object [ ("enabled", J.Bool enabled) ])
              in
              set_leaf config segments value
          | _ -> set_leaf config segments value)
      | _ -> (
          match (value, value_at config segments) with
          | Some (J.Object fields), Some (J.Object _)
            when strategy = Upsert ->
              if case_insensitive_table_path segments then
                set_at_path config segments
                  (merge_case_insensitive
                     (Option.get (value_at config segments))
                     (J.Object fields))
              else
                set_at_path config segments
                  (merge_at segments
                     (Option.get (value_at config segments))
                     (J.Object fields))
          | _ -> set_leaf config segments value))
(* ---------- validation ---------- *)
type write_error = S.config_manager_error
let validation_error message =
  S.write_error S.Config_validation_error message
let reserved_provider_ids = [ "openai"; "ollama"; "lmstudio" ]
let validate_user_config config =
  let approval =
    match value_at config [ "approval_policy" ] with
    | None | Some (J.Object _) -> Ok ()
    | Some (J.String ("on-request" | "on-failure" | "never")) -> Ok ()
    | Some (J.String "untrusted") ->
        Error
          (validation_error
             "approval_policy = \"untrusted\" is no longer supported; \
              remove this setting")
    | Some _ ->
        Error (validation_error "invalid value for `approval_policy`")
  in
  match approval with
  | Error _ as e -> e
  | Ok () -> (
      let threshold =
        match
          value_at config
            [ "features"; "guardianv2"; "review_threshold" ]
        with
        | None -> Ok ()
        | Some (J.Number text) -> (
            match float_of_string_opt text with
            | Some f when f >= 0.0 && f <= 1.0 -> Ok ()
            | _ ->
                Error
                  (validation_error
                     "Guardian v2 review_threshold must be between 0.0 \
                      and 1.0"))
        | Some _ ->
            Error
              (validation_error
                 "Guardian v2 review_threshold must be between 0.0 and \
                  1.0")
      in
      match threshold with
      | Error _ as e -> e
      | Ok () -> (
          match value_at config [ "model_providers" ] with
          | Some (J.Object providers) -> (
              let conflicts =
                List.filter_map
                  (fun (id, provider) ->
                    if not (List.mem id reserved_provider_ids) then None
                    else if id = "openai" then
                      let fields = object_fields provider in
                      if
                        List.for_all
                          (fun (k, _) -> k = "model_catalog_url")
                          fields
                      then None
                      else Some id
                    else Some id)
                  providers
              in
              match conflicts with
              | [] -> Ok ()
              | ids ->
                  Error
                    (validation_error
                       (Printf.sprintf
                          "model_providers contains reserved built-in \
                           provider IDs: %s. Built-in providers cannot \
                           be overridden. Rename your custom provider \
                           (for example, `openai-custom`)."
                          (String.concat ", "
                             (List.map (fun id -> "`" ^ id ^ "`") ids)))))
          | _ -> Ok ()))
(* Written feature toggles in an edit batch, for requirement
   conflict checks.  Only explicitly written values count; stale
   values already in the file do not. *)
let written_feature_values edits =
  List.concat_map
    (fun (segments, value, _strategy) ->
      match (segments, value) with
      | [ "experimental_use_unified_exec_tool" ], Some (J.Bool b) ->
          [ ("unified_exec", b) ]
      | [ "features"; name ], Some (J.Bool b) -> [ (name, b) ]
      | [ "features"; name; "enabled" ], Some (J.Bool b) -> [ (name, b) ]
      | [ "features"; name ], Some (J.Object fields) -> (
          match List.assoc_opt "enabled" fields with
          | Some (J.Bool b) -> [ (name, b) ]
          | _ -> [])
      | [ "features" ], Some (J.Object fields) ->
          List.filter_map
            (fun (name, v) ->
              match v with
              | J.Bool b -> Some (name, b)
              | J.Object sub -> (
                  match List.assoc_opt "enabled" sub with
                  | Some (J.Bool b) -> Some (name, b)
                  | _ -> None)
              | _ -> None)
            fields
      | _ -> [])
    edits
let feature_requirement_conflict req edits =
  List.find_map
    (fun (name, written) ->
      match List.assoc_opt name req.feature_requirements with
      | Some required when required <> written ->
          Some
            (validation_error
               (Printf.sprintf
                  "invalid value for `features`: `features.%s=%s` \
                   conflicts with the managed requirement \
                   `features.%s=%s`"
                  name
                  (if written then "true" else "false")
                  name
                  (if required then "true" else "false")))
      | _ -> None)
    (written_feature_values edits)
(* ---------- TOML document editor (formatting preservation) ---------- *)
let split_lines text =
  if text = "" then []
  else
    let lines = String.split_on_char '\n' text in
    (* drop the empty tail produced by a trailing newline *)
    match List.rev lines with
    | "" :: rest -> List.rev rest
    | _ -> lines
let join_lines lines =
  if lines = [] then "" else String.concat "\n" lines ^ "\n"
let trim s =
  let n = String.length s in
  let rec first i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t') then first (i + 1) else i
  in
  let rec last i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then last (i - 1)
    else i
  in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)
let section_of_line line =
  let t = trim line in
  if
    String.length t >= 2 && t.[0] = '[' && t.[String.length t - 1] = ']'
    && not (starts_with "[[" t)
  then Some (trim (String.sub t 1 (String.length t - 2)))
  else None
let unquote_key key =
  let key = trim key in
  let n = String.length key in
  if n >= 2 && (key.[0] = '"' || key.[0] = '\'') && key.[n - 1] = key.[0]
  then String.sub key 1 (n - 2)
  else key
let key_of_line line =
  match String.index_opt line '=' with
  | None -> None
  | Some i ->
      let key = unquote_key (String.sub line 0 i) in
      if key = "" || starts_with "#" (trim line) then None else Some key
let toml_scalar = function
  | J.String s -> Printf.sprintf "%S" s
  | J.Bool b -> if b then "true" else "false"
  | J.Number text -> text
  | J.Array items ->
      "[" ^ String.concat ", " (List.map (fun v ->
        match v with J.String s -> Printf.sprintf "%S" s | _ -> "null") items)
      ^ "]"
  | _ -> "null"
let is_scalar = function
  | J.String _ | J.Bool _ | J.Number _ | J.Array _ -> true
  | _ -> false
(* Replace the value part of [key = value # comment], preserving
   key spelling, spacing before [=] and any trailing comment. *)
let replace_line_value line value_text =
  match String.index_opt line '=' with
  | None -> line
  | Some i ->
      let rest = String.sub line (i + 1) (String.length line - i - 1) in
      let comment =
        let rec find j in_string quote =
          if j >= String.length rest then None
          else if in_string then
            if rest.[j] = quote then find (j + 1) false quote
            else find (j + 1) true quote
          else if rest.[j] = '"' || rest.[j] = '\'' then
            find (j + 1) true rest.[j]
          else if rest.[j] = '#' then
            Some (String.sub rest j (String.length rest - j))
          else find (j + 1) false quote
        in
        find 0 false '"'
      in
      String.sub line 0 (i + 1)
      ^ " " ^ value_text
      ^ (match comment with Some c -> " " ^ c | None -> "")
(* Set a scalar at [section] + [key] in the document, preserving
   comments and order; appends at the end of the section (or a new
   section at EOF) when absent.  Case-insensitive key match is used
   for shell-filter tables. *)
let document_set_scalar document ~section ~key value =
  let lines = split_lines document in
  let case_insensitive = section = "shell_environment_policy.filters" in
  let key_matches k =
    if case_insensitive then lower_key k = lower_key key else k = key
  in
  let rec scan current_section index = function
    | [] -> None
    | line :: rest -> (
        match section_of_line line with
        | Some name -> scan name (index + 1) rest
        | None ->
            if current_section = section then
              match key_of_line line with
              | Some k when key_matches k -> Some index
              | _ -> scan current_section (index + 1) rest
            else scan current_section (index + 1) rest)
  in
  match scan "" 0 lines with
  | Some index ->
      join_lines
        (List.mapi
           (fun i line ->
             if i = index then replace_line_value line (toml_scalar value)
             else line)
           lines)
  | None ->
      (* find end of target section *)
      let rec section_end current index last = function
        | [] -> if current = section then List.length lines else last
        | line :: rest -> (
            match section_of_line line with
            | Some name ->
                if current = section then index
                else section_end name (index + 1) last rest
            | None -> section_end current (index + 1) last rest)
      in
      let quoted_key =
        if
          String.exists
            (fun c ->
              not
                ((c >= 'a' && c <= 'z')
                || (c >= 'A' && c <= 'Z')
                || (c >= '0' && c <= '9')
                || c = '_' || c = '-'))
            key
        then Printf.sprintf "%S" key
        else key
      in
      let new_line = quoted_key ^ " = " ^ toml_scalar value in
      if section = "" then
        (* root keys go before the first section *)
        let rec first_section index = function
          | [] -> index
          | line :: rest ->
              if section_of_line line <> None then index
              else first_section (index + 1) rest
        in
        let at = first_section 0 lines in
        let before, after =
          List.partition (fun (i, _) -> i < at)
            (List.mapi (fun i l -> (i, l)) lines)
        in
        join_lines (List.map snd before @ [ new_line ] @ List.map snd after)
      else
        let at = section_end "" 0 (-1) lines in
        if at >= 0 then
          let before, after =
            List.partition (fun (i, _) -> i < at)
              (List.mapi (fun i l -> (i, l)) lines)
          in
          join_lines (List.map snd before @ [ new_line ] @ List.map snd after)
        else
          join_lines
            (lines
            @ (if lines = [] then [] else [ "" ])
            @ [ "[" ^ section ^ "]"; new_line ])
let document_clear_key document ~section ~key =
  let lines = split_lines document in
  let case_insensitive = section = "shell_environment_policy.filters" in
  let key_matches k =
    if case_insensitive then lower_key k = lower_key key else k = key
  in
  let rec scan current_section acc = function
    | [] -> List.rev acc
    | line :: rest -> (
        match section_of_line line with
        | Some name -> scan name (line :: acc) rest
        | None ->
            if
              current_section = section
              && (match key_of_line line with
                  | Some k -> key_matches k
                  | None -> false)
            then scan current_section acc rest
            else scan current_section (line :: acc) rest)
  in
  join_lines (scan "" [] lines)
(* toml_value_to_item: nested tables become explicit tables. *)
type toml_item =
  | Item_table of bool * (string * toml_item) list (* explicit *)
  | Item_value of J.t
let rec toml_value_to_item = function
  | J.Object fields ->
      Item_table
        (true, List.map (fun (k, v) -> (k, toml_value_to_item v)) fields)
  | value -> Item_value value
let item_is_explicit_table = function
  | Item_table (explicit, _) -> explicit
  | Item_value _ -> false
let item_get item key =
  match item with
  | Item_table (_, fields) -> List.assoc_opt key fields
  | Item_value _ -> None
module C = Codex_appserver_credential_provider_remapping_semantics
let providers_path = C.providers_path
let credential_new = C.credential_new
let credential_apply edits config segments value strategy =
  C.credential_apply edits config segments value
    (match strategy with Upsert -> C.Upsert | Replace -> C.Replace)
let validate_remapping = C.validate_remapping
(* ---------- config manager service ---------- *)
type service = {
  home : string;
  mutable user_path : string;
  mutable document : string;
  mutable user_config : J.t;
  lower_layers : layer list; (* below user, low to high *)
  upper_layers : layer list; (* above user, low to high *)
  requirements : requirements;
  ignore_user_config : bool;
  mutable other_documents : (string * string) list;
}
let make_service ~home ?user_path ?(document = "") ?(user_config = J.Object [])
    ?(lower_layers = []) ?(upper_layers = [])
    ?(requirements = empty_requirements) ?(ignore_user_config = false)
    ?(other_documents = []) () =
  {
    home;
    user_path = Option.value user_path ~default:(home ^ "/config.toml");
    document;
    user_config;
    lower_layers;
    upper_layers;
    requirements;
    ignore_user_config;
    other_documents;
  }
let user_layer service =
  make_layer (User (service.user_path, None)) service.user_config
let layers_of service =
  service.lower_layers @ [ user_layer service ] @ service.upper_layers
let effective_of service =
  project_requirements service.requirements
    (effective_config (layers_of service))
let read_service service ~include_layers =
  read_layers ~layers_low_to_high:(layers_of service)
    ~requirements:service.requirements ~include_layers
let version_of_document document =
  "sha256:" ^ Digest.to_hex (Digest.string document)
let service_version service = version_of_document service.document
type write_response = {
  status : string; (* "ok" | "okOverridden" *)
  overridden : (layer_source * J.t) option;
  version : string;
  file_path : string;
}
(* Overriding layer/value for one written path, if a layer above
   the user (or requirements) makes the effective value differ
   from the user value. *)
let override_for service segments =
  let user_value = value_at service.user_config segments in
  let effective = effective_of service in
  let effective_value = value_at effective segments in
  (* shell representation switch: a managed exclude/include_only
     representation nulls a user filters write and vice versa *)
  let shell_representation_override =
    match segments with
    | [ "shell_environment_policy"; "filters"; _ ] ->
        List.exists
          (fun (layer : layer) ->
            value_at layer.config [ "shell_environment_policy"; "exclude" ]
            <> None
            || value_at layer.config
                 [ "shell_environment_policy"; "include_only" ]
               <> None)
          service.upper_layers
    | [ "shell_environment_policy"; ("exclude" | "include_only") ] ->
        List.exists
          (fun (layer : layer) ->
            value_at layer.config [ "shell_environment_policy"; "filters" ]
            <> None)
          service.upper_layers
    | _ -> false
  in
  if shell_representation_override then
    let source =
      List.rev service.upper_layers
      |> List.find_map (fun (layer : layer) ->
             if
               value_at layer.config [ "shell_environment_policy" ]
               <> None
             then Some layer.source
             else None)
    in
    Option.map (fun source -> (source, J.Null)) source
  else if user_value = effective_value then None
  else if user_value = None && effective_value = None then None
  else if
    (* a structured-feature write is overridden only when the
       toggle itself differs; unrelated managed sub-settings do
       not override it *)
    match segments with
    | [ "features"; name ] when is_structured_feature name ->
        let toggle = function
          | Some (J.Bool b) -> Some b
          | Some (J.Object fields) -> (
              match List.assoc_opt "enabled" fields with
              | Some (J.Bool b) -> Some b
              | _ -> None)
          | _ -> None
        in
        toggle user_value = toggle effective_value
        && toggle user_value <> None
    | _ -> false
  then None
  else
    let upper =
      List.rev service.upper_layers
      |> List.find_map (fun (layer : layer) ->
             let defines =
               value_at layer.config segments <> None
               ||
               match segments with
               | "features" :: name :: _ :: _
                 when is_structured_feature name -> (
                   match value_at layer.config [ "features"; name ] with
                   | Some (J.Bool _) -> true
                   | _ -> false)
               | [ "features"; name; _ ]
                 when is_structured_feature name -> (
                   match value_at layer.config [ "features"; name ] with
                   | Some (J.Bool _) -> true
                   | _ -> false)
               | _ -> false
             in
             if defines then Some layer.source else None)
    in
    match (upper, effective_value) with
    | Some source, Some value ->
        let value =
          match segments with
          | [ "features"; name ] when is_structured_feature name -> (
              let upper_bool =
                List.rev service.upper_layers
                |> List.find_map (fun (layer : layer) ->
                       match value_at layer.config segments with
                       | Some (J.Bool b) -> Some b
                       | _ -> None)
              in
              match upper_bool with
              | Some b -> J.Bool b
              | None -> value)
          | _ -> value
        in
        let value =
          if
            match segments with
            | "otel" :: _ -> true
            | _ -> false
          then
            (* redact exporter headers in override metadata *)
            let wrapped =
              S.redact_config_otel
                (set_at_path (J.Object []) segments value)
            in
            Option.value (value_at wrapped segments) ~default:value
          else value
        in
        Some (source, value)
    | Some source, None -> Some (source, J.Null)
    | None, _ -> None
let document_apply_edit service segments value =
  match (List.rev segments, value) with
  | last :: rev_parents, Some v when is_scalar v ->
      let section = String.concat "." (List.rev rev_parents) in
      service.document <-
        document_set_scalar service.document ~section ~key:last v
  | last :: rev_parents, None ->
      let section = String.concat "." (List.rev rev_parents) in
      service.document <-
        document_clear_key service.document ~section ~key:last
  | _ -> ()
(* Shared write path for write_value and batch_write: gates in
   upstream order (path, version, exact-managed, legacy, shell
   duplicate, feature requirement, candidate validation,
   credential remapping), then apply atomically. *)
let apply_edits service ~file_path ~expected_version edits =
  let target = Option.value file_path ~default:service.user_path in
  if target <> service.user_path then
    Error
      (S.write_error S.Config_layer_readonly
         "Only writes to the user config are allowed")
  else if service.ignore_user_config then
    Error
      (S.write_error S.Config_layer_readonly
         "The user configuration is not writable.")
  else
    match expected_version with
    | Some expected when expected <> service_version service ->
        Error
          (S.write_error S.Config_version_conflict
             "Configuration was modified since last read. Fetch latest \
              version and retry.")
    | _ -> (
        let parsed =
          List.fold_left
            (fun acc (key_path, value, strategy) ->
              match acc with
              | Error _ -> acc
              | Ok list -> (
                  match S.parse_key_path key_path with
                  | Error message -> Error (validation_error message)
                  | Ok segments -> Ok (list @ [ (segments, value, strategy) ])))
            (Ok []) edits
        in
        match parsed with
        | Error _ as e -> e
        | Ok edits -> (
            let exact_error =
              List.find_map
                (fun (segments, _, _) ->
                  match exact_managed_field service.requirements segments with
                  | Some field ->
                      Some
                        (S.write_error S.Config_requirement_readonly
                           (Printf.sprintf
                              "`%s` is managed by requirements and cannot \
                               be changed"
                              field))
                  | None -> None)
                edits
            in
            match exact_error with
            | Some error -> Error error
            | None -> (
                let legacy_error =
                  List.find_map
                    (fun (segments, value, _) ->
                      match
                        S.legacy_profile_gate ~segments
                          ~value_is_null:(value = None)
                      with
                      | Error e -> Some e
                      | Ok () -> None)
                    edits
                in
                match legacy_error with
                | Some error -> Error error
                | None -> (
                    let shell_dup_error =
                      List.find_map
                        (fun (segments, value, _) ->
                          match (segments, value) with
                          | [ "shell_environment_policy"; "filters" ],
                            Some (J.Object _ as table)
                            when duplicate_case_variant_keys table ->
                              Some
                                (validation_error
                                   "duplicate shell environment filter \
                                    keys differ only by case")
                          | _ -> None)
                        edits
                    in
                    match shell_dup_error with
                    | Some error -> Error error
                    | None -> (
                        match
                          feature_requirement_conflict
                            service.requirements edits
                        with
                        | Some error -> Error error
                        | None ->
                            let effective_before = effective_of service in
                            let credential =
                              credential_new service.user_config
                            in
                            let candidate =
                              List.fold_left
                                (fun config (segments, value, strategy) ->
                                  if
                                    List.length segments >= 3
                                    && List.filteri (fun i _ -> i < 3)
                                         segments
                                       = providers_path
                                  then
                                    let config, _ =
                                      credential_apply credential config
                                        segments value strategy
                                    in
                                    config
                                  else
                                    apply_edit
                                      ~effective:effective_before config
                                      segments value strategy)
                                service.user_config edits
                            in
                            (match validate_user_config candidate with
                             | Error _ as e -> e
                             | Ok () ->
                                 let layers =
                                   List.map
                                     (fun (layer : layer) ->
                                       (layer.config, false))
                                     service.lower_layers
                                   @ [ (candidate, true) ]
                                   @ List.map
                                       (fun (layer : layer) ->
                                         (layer.config, false))
                                       service.upper_layers
                                 in
                                 (match
                                    validate_remapping credential
                                      ~original_user_config:
                                        service.user_config
                                      ~user_config:candidate
                                      ~layers_low_to_high:layers
                                  with
                                  | Error message ->
                                      Error (validation_error message)
                                  | Ok () ->
                                      let _ = effective_before in
                                      service.user_config <- candidate;
                                      List.iter
                                        (fun (segments, value, _) ->
                                          document_apply_edit service
                                            segments value)
                                        edits;
                                      let overridden =
                                        List.find_map
                                          (fun (segments, _, _) ->
                                            override_for service segments)
                                          edits
                                      in
                                      Ok
                                        {
                                          status =
                                            (if overridden = None then "ok"
                                             else "okOverridden");
                                          overridden;
                                          version =
                                            service_version service;
                                          file_path = target;
                                        })))))))
let write_value service ~file_path ~key_path ~value ~strategy
    ~expected_version =
  apply_edits service ~file_path ~expected_version
    [ (key_path, value, strategy) ]
let batch_write service ~file_path ~expected_version edits =
  apply_edits service ~file_path ~expected_version edits
(* ---------- model providers ---------- *)
let builtin_providers =
  [
    ("openai", "OpenAI");
    ("amazon-bedrock", "Amazon Bedrock Mantle");
    ("amazon-bedrock-runtime", "Amazon Bedrock Runtime");
    ("gcp", "Google Cloud Vertex AI");
  ]
let uses_builtin_auth name = name = "OpenAI"
let has_external_auth config =
  let base_url_external =
    match value_at config [ "base_url" ] with
    | Some (J.String url) ->
        contains_substring url "@" || contains_substring url "?"
    | _ -> false
  in
  base_url_external
  || List.exists
       (fun key -> value_at config [ key ] <> None)
       [ "auth"; "gateway_oauth"; "aws"; "experimental_bearer_token" ]
  || value_at config [ "requires_openai_auth" ] = Some (J.Bool true)
  || List.exists
       (fun key ->
         match value_at config [ key ] with
         | Some (J.Object fields) -> fields <> []
         | _ -> false)
       [ "http_headers"; "env_http_headers"; "query_params" ]
let valid_endpoint url =
  (starts_with "http://" url || starts_with "https://" url)
  && (not (contains_substring url "@"))
  && (not (contains_substring url "?"))
  && not (contains_substring url "#")
type provider_summary = {
  id : string;
  name : string;
  can_edit : bool;
  base_url : string option;
  settings : J.t;
}
let supported_fields id config =
  let is_builtin = List.mem_assoc id builtin_providers in
  match id with
  | "amazon-bedrock" | "amazon-bedrock-runtime" ->
      if value_at config [ "auth" ] <> None then []
      else if value_at config [ "aws"; "credential_export" ] <> None then
        [ "aws.region" ]
      else [ "aws.profile"; "aws.region" ]
  | "gcp" -> [ "project_id"; "location"; "credential_file" ]
  | _ -> if is_builtin then [] else [ "name"; "base_url"; "env_key" ]
let field_writable service id field =
  if service.ignore_user_config then false
  else
    let segments =
      "model_providers" :: id :: String.split_on_char '.' field
    in
    not
      (List.exists
         (fun (layer : layer) -> value_at layer.config segments <> None)
         service.upper_layers)
let summarize_provider service id =
  let effective = effective_of service in
  let config =
    Option.value
      (value_at effective [ "model_providers"; id ])
      ~default:(J.Object [])
  in
  let builtin_name = List.assoc_opt id builtin_providers in
  let name =
    match builtin_name with
    | Some name -> name
    | None -> (
        match value_at config [ "name" ] with
        | Some (J.String name) -> name
        | _ -> id)
  in
  let builtin_auth = uses_builtin_auth name in
  let requires_rename =
    builtin_name = None && (trim name = "" || builtin_auth)
  in
  let external_auth = builtin_auth || has_external_auth config in
  let base_url =
    let raw =
      if id = "openai" then value_at effective [ "openai_base_url" ]
      else value_at config [ "base_url" ]
    in
    match raw with
    | Some (J.String url) when valid_endpoint url -> Some url
    | _ -> None
  in
  let string_field path =
    match value_at config path with
    | Some (J.String s) -> J.String s
    | _ -> J.Null
  in
  let settings =
    match id with
    | "openai" -> J.Object [ ("type", J.String "openai") ]
    | "amazon-bedrock" | "amazon-bedrock-runtime" ->
        J.Object
          [
            ("type", J.String "bedrock");
            ("profile", string_field [ "aws"; "profile" ]);
            ("region", string_field [ "aws"; "region" ]);
          ]
    | "gcp" ->
        J.Object
          [
            ("type", J.String "gcp");
            ("project_id", string_field [ "project_id" ]);
            ("location", string_field [ "location" ]);
            ("credential_file", string_field [ "credential_file" ]);
          ]
    | _ ->
        let env_key = string_field [ "env_key" ] in
        let mode =
          if external_auth then "externallyConfigured"
          else if env_key <> J.Null then "environmentVariable"
          else "none"
        in
        J.Object
          [
            ("type", J.String "customGateway");
            ( "auth",
              J.Object
                [ ("mode", J.String mode); ("envKey", env_key) ] );
          ]
  in
  let can_edit =
    List.exists
      (fun field ->
        (field = "name" || not requires_rename)
        && (field <> "env_key" || not external_auth)
        && field_writable service id field)
      (supported_fields id config)
  in
  { id; name; can_edit; base_url; settings }
type provider_list = {
  data : provider_summary list;
  default_provider_id : string;
  can_change_default : bool;
}
let model_provider_list service =
  let effective = effective_of service in
  let configured =
    match value_at effective [ "model_providers" ] with
    | Some (J.Object fields) -> List.map fst fields
    | _ -> []
  in
  let ids =
    List.sort_uniq String.compare
      ("openai"
      :: List.filter
           (fun id -> id <> "ollama" && id <> "lmstudio")
           configured)
  in
  let required =
    match value_at service.requirements.toml [ "model_provider" ] with
    | Some (J.String id) -> Some id
    | _ -> None
  in
  let default_provider_id =
    match required with
    | Some id -> id
    | None -> (
        match value_at effective [ "model_provider" ] with
        | Some (J.String id) -> id
        | _ -> "openai")
  in
  let selection_precedence =
    List.rev (layers_of service)
    |> List.find_map (fun (layer : layer) ->
           if value_at layer.config [ "model_provider" ] <> None then
             Some (precedence layer.source)
           else None)
  in
  let can_change_default =
    required = None && (not service.ignore_user_config)
    && (match selection_precedence with
        | None -> true
        | Some p -> p <= precedence (User (service.user_path, None)))
  in
  {
    data = List.map (summarize_provider service) ids;
    default_provider_id;
    can_change_default;
  }
let model_provider_default_set service provider_id =
  if service.ignore_user_config then
    Error
      (S.write_error S.Config_layer_readonly
         "The user configuration is not writable.")
  else
    write_value service ~file_path:None ~key_path:"model_provider"
      ~value:(Some (J.String provider_id)) ~strategy:Replace
      ~expected_version:None
(* Provider settings patch: tri-state fields (absent / clear / set)
   applied to the latest user config, so an intervening writer's
   sibling fields survive (last-write-wins for patched fields).
   Patching a field pinned above the user layer is readonly. *)
type provider_patch = {
  provider_id : string option;
  name : string option option;
  base_url : string option option;
  env_key : string option option;
}
let slugify name =
  String.lowercase_ascii name
  |> String.map (fun c ->
         if (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') then c
         else '-')
let model_provider_config_write service patch =
  let id =
    match patch.provider_id with
    | Some id -> id
    | None ->
        let base =
          match patch.name with
          | Some (Some name) -> slugify name
          | _ -> "gateway"
        in
        let configured =
          match
            value_at (effective_of service) [ "model_providers" ]
          with
          | Some (J.Object fields) -> List.map fst fields
          | _ -> []
        in
        if List.mem base configured then
          let rec fresh n =
            let candidate = Printf.sprintf "%s-%d" base n in
            if List.mem candidate configured then fresh (n + 1)
            else candidate
          in
          fresh 2
        else base
  in
  let pinned field =
    not (field_writable service id field)
    && not service.ignore_user_config
  in
  let touches_pinned =
    (patch.name <> None && pinned "name")
    || (patch.base_url <> None && pinned "base_url")
    || (patch.env_key <> None && pinned "env_key")
  in
  if service.ignore_user_config || touches_pinned then
    Error
      (S.write_error S.Config_layer_readonly
         "The user configuration is not writable.")
  else begin
    let apply_field config field = function
      | None -> config
      | Some None ->
          clear_at_path config [ "model_providers"; id; field ]
      | Some (Some value) ->
          set_at_path config
            [ "model_providers"; id; field ] (J.String value)
    in
    (* A clear of a field the user layer does not set is a no-op
       that leaves the document untouched. *)
    let user_provider =
      value_at service.user_config [ "model_providers"; id ]
    in
    let noop_clear field value =
      value = Some None
      && (match user_provider with
          | Some provider -> value_at provider [ field ] = None
          | None -> true)
    in
    if
      noop_clear "base_url" patch.base_url
      && patch.name = None && patch.env_key = None
    then Ok (summarize_provider service id)
    else begin
      let config = service.user_config in
      let config = apply_field config "name" patch.name in
      let config = apply_field config "base_url" patch.base_url in
      let config = apply_field config "env_key" patch.env_key in
      service.user_config <- config;
      Ok (summarize_provider service id)
    end
  end
(* prepare/commit provider setup: commit re-checks the version
   captured at prepare time. *)
type prepared_provider_write = {
  expected_version : string;
  provider_id : string;
  settings : (string * string option) list;
}
let prepare_provider_config service provider_id settings =
  {
    expected_version = service_version service;
    provider_id;
    settings;
  }
let commit_provider_config service prepared =
  if prepared.expected_version <> service_version service then
    Error
      (S.write_error S.Config_version_conflict
         "Configuration was modified since last read. Fetch latest \
          version and retry.")
  else
    let edits =
      List.map
        (fun (key, value) ->
          ( Printf.sprintf "model_providers.%s.%s" prepared.provider_id
              key,
            Option.map (fun v -> J.String v) value,
            Replace ))
        prepared.settings
    in
    batch_write service ~file_path:None ~expected_version:None edits
(* ---------- auth policy / search / psp decisions ---------- *)
type auth_policy = {
  allowed_login_methods : string list option;
  allowed_chatgpt_workspaces : string list option;
}
let auth_policy_of_requirements req =
  let strings key =
    match value_at req.toml [ key ] with
    | Some (J.Array items) ->
        Some
          (List.filter_map
             (function J.String s -> Some s | _ -> None)
             items)
    | _ -> None
  in
  {
    allowed_login_methods = strings "allowed_login_methods";
    allowed_chatgpt_workspaces = strings "allowed_chatgpt_workspaces";
  }
(* The auth manager snapshots the startup policy; later unusable
   requirements changes do not move it. *)
type auth_manager = { snapshot : auth_policy }
let auth_manager_of_policy snapshot = { snapshot }
let is_login_method_allowed manager method_ =
  match manager.snapshot.allowed_login_methods with
  | None -> true
  | Some methods -> List.mem method_ methods
let effective_chatgpt_workspaces manager =
  manager.snapshot.allowed_chatgpt_workspaces
(* allowed_login_methods follows the current forced workspaces:
   chatgpt is allowed when no workspace restriction is forced or
   the forced set intersects the managed workspaces. *)
let allowed_login_methods manager ~forced_workspaces =
  match forced_workspaces with
  | None -> [ "api"; "chatgpt" ]
  | Some forced -> (
      match manager.snapshot.allowed_chatgpt_workspaces with
      | None -> [ "api"; "chatgpt" ]
      | Some managed ->
          if List.exists (fun w -> List.mem w managed) forced then
            [ "api"; "chatgpt" ]
          else [ "api" ])
(* load_default_config after a selected-config load failure keeps
   managed requirements and the selected user path. *)
let load_default_config ~selected_path ~requirements ~selected_valid =
  if selected_valid then Ok (selected_path, requirements)
  else Ok (selected_path, requirements)
let load_latest_config ~selected_valid =
  if selected_valid then Ok ()
  else Error "selected config failed to load"
(* search-mcp preference from effective thread settings *)
let use_search_mcp ~requested effective =
  if not requested then false
  else if value_at effective [ "web_search" ] = Some (J.String "disabled")
  then false
  else if
    match value_at effective [ "chatgpt_base_url" ] with
    | Some (J.String url) -> not (contains_substring url "chatgpt.com")
    | _ -> false
  then false
  else if
    value_at effective [ "tools"; "web_search"; "location" ] <> None
    || value_at effective [ "tools"; "web_search"; "context_size" ]
       <> None
  then false
  else if
    value_at effective
      [ "apps"; "connector_openai_search_service"; "tools"; "web_run";
        "enabled" ]
    = Some (J.Bool false)
  then false
  else true
type psp_routing = {
  enabled : bool;
  cookie : string option;
  proxy_policy : string;
  system_proxy_fallback : bool;
}
let psp_routing effective =
  let enabled =
    match value_at effective [ "features"; "psp" ] with
    | Some (J.Bool b) -> b
    | Some (J.Object fields) ->
        List.assoc_opt "enabled" fields = Some (J.Bool true)
    | _ -> false
  in
  {
    enabled;
    cookie = (if enabled then Some "oai-chat-psp=true" else None);
    proxy_policy = "reqwestDefault";
    system_proxy_fallback = enabled;
  }
(* Thread refresh: preserved session layers resolve before
   materialization; runtime feature enablement applies unless the
   refreshed user layer explicitly disables the feature. *)
type refreshed_thread = {
  model_provider_id : string;
  log_dir : string option;
  features_enabled : string list;
}
let refresh_thread_config ~preserved_layers ~user_config ~runtime_features
    ~known_providers ~user_path =
  let layers =
    preserved_layers
    @ [ make_layer (User (user_path, None)) user_config ]
  in
  (* session layers outrank the user layer for provider selection *)
  let session_provider =
    List.find_map
      (fun (layer : layer) ->
        match layer.source with
        | Session_flags -> (
            match value_at layer.config [ "model_provider" ] with
            | Some (J.String id) -> Some id
            | _ -> None)
        | _ -> None)
      preserved_layers
  in
  let effective = effective_config layers in
  let provider =
    match session_provider with
    | Some id -> id
    | None -> (
        match value_at effective [ "model_provider" ] with
        | Some (J.String id) -> id
        | _ -> "openai")
  in
  if not (List.mem provider known_providers) then
    Error (Printf.sprintf "model provider `%s` is unavailable" provider)
  else
    match validate_user_config user_config with
    | Error _ ->
        Error
          (Printf.sprintf "invalid data in %s" user_path)
    | Ok () ->
        let feature_enabled name =
          match value_at user_config [ "features"; name ] with
          | Some (J.Bool b) -> b
          | Some (J.Object fields) ->
              List.assoc_opt "enabled" fields = Some (J.Bool true)
          | _ -> (
              match List.assoc_opt name runtime_features with
              | Some b -> b
              | None -> false)
        in
        Ok
          {
            model_provider_id = provider;
            log_dir =
              (match value_at effective [ "log_dir" ] with
               | Some (J.String dir) -> Some dir
               | _ -> None);
            features_enabled =
              List.filter feature_enabled
                (List.map fst runtime_features);
          }
(* Permission config reload merges session layers; disabled layers
   contribute no profiles. *)
let permission_profiles layers_low_to_high =
  let effective = effective_config layers_low_to_high in
  match value_at effective [ "permissions" ] with
  | Some (J.Object fields) ->
      (* preserve first-appearance order across layers *)
      let ordered =
        List.fold_left
          (fun acc layer ->
            if layer.disabled then acc
            else
              match value_at layer.config [ "permissions" ] with
              | Some (J.Object profiles) ->
                  List.fold_left
                    (fun acc (id, _) ->
                      if List.mem id acc then acc else acc @ [ id ])
                    acc profiles
              | _ -> acc)
          [] layers_low_to_high
      in
      List.filter (fun id -> List.mem_assoc id fields) ordered
  | _ -> []
