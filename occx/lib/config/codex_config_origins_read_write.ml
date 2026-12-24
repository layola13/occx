(* Config origins / config-read shaping / config-write decision
   semantics for the app-server config surface.

   Upstream correspondence (baseline 52baeae):
   - config/src/state.rs origins_with_path_filter + effective_config
     layer walk, config/src/fingerprint.rs record_origins +
     version_for_toml, config/src/config_layer_source.rs
     effective_values (via Codex_config_layer_source).
   - app-server/src/config_manager_service.rs config_read_response
     origins shaping, apply_edits / persist_user_edits decision
     order, parse_key_path / writable_key_path, apply_merge /
     clear_path / sparse_overlay, override metadata
     (compute_override_metadata / first_overridden_edit /
     find_effective_layer / override_message), validate_config.
   - app-server/src/config_manager_service_credential_edits.rs
     CredentialProviderEdits (apply / remapping / validate shape;
     validate_credential_provider itself is network-proxy and is
     injected).
   - config/src/merge.rs shell_environment_filter_entry +
     ShellEnvironmentPolicyFilterRepresentation from_path/from_edit.

   The app-server binary currently returns empty origins/layers
   and a config object without the full flattened key set; this
   module is the config-track library half the integrator wires
   into config/read + config/value/write + config/batchWrite.
   Persistence (ConfigEditsBuilder apply), layer loading, the
   typed ConfigToml -> ApiConfig projection and otel redaction
   stay with their owners and are injected where needed.

   Reuse (copy-style, config links only unix/str): precise
   version digest + record_origins from
   Codex_config_fingerprint_precision, key-alias normalization
   from Codex_config_fingerprint_precision (precise remove-first
   form), merge + structured-feature paths from
   Codex_config_merge, feature-policy filtering from
   Codex_config_extensions, exact-requirement lookup from
   Codex_config_requirements, edit representation from
   Codex_toml_edit.  ococ has no config origins or app-server
   config write surface. *)

module T = Codex_toml
module L = Codex_config_layer_source
module Merge = Codex_config_merge
module Fingerprint = Codex_config_fingerprint_precision
module Extensions = Codex_config_extensions
module Edit = Codex_toml_edit

(* ---------- layer metadata / version digest ---------- *)

type config_layer_metadata = {
  name : L.config_layer_source;
  version : string;
}

(* version_for_toml: sha256 over the precise canonical JSON
   (serde_json::to_value + sort_all_objects).  The older
   Codex_config_layer_stack_state.version_for_toml renders
   floats/datetimes imprecisely; layer versions that cross the
   app-server wire (origins, layers, write expected_version)
   must use this digest. *)
let version_for_toml = Fingerprint.version_for_toml_precise

let metadata_of_layer (layer : L.config_layer) =
  { name = layer.name; version = version_for_toml layer.config }

(* A materialized layer with its precise version filled in
   (ConfigLayerEntry::new computes version at construction). *)
let layer_with_version (layer : L.config_layer) =
  { layer with version = version_for_toml layer.config }

let enabled_layers_low_to_high layers =
  layers |> L.sort_layers
  |> List.filter (fun layer -> not (L.is_disabled layer))

let enabled_layers_high_to_low layers =
  List.rev (enabled_layers_low_to_high layers)

let all_layers_high_to_low layers = List.rev (L.sort_layers layers)

(* get_active_user_layer: highest-precedence user layer,
   including a disabled one (state.rs searches all layers). *)
let active_user_layer layers =
  layers |> L.sort_layers |> List.rev
  |> List.find_opt (fun (layer : L.config_layer) ->
         match layer.name with L.User _ -> true | _ -> false)

(* ---------- normalized / effective values ---------- *)

(* normalized_layer_values: key aliases, then feature-policy
   filtering.  [allows] is the host FeaturePolicy predicate;
   the default host allows everything. *)
let normalized_layer_values ~allows config =
  let values = Fingerprint.normalize_key_aliases_precise config in
  fst (Extensions.filter_feature_settings ~allows values)

(* effective_config over the enabled layers (state.rs): each
   layer contributes normalized effective_values merged
   low-to-high.  Gateway provider pinning and required-provider
   definitions are requirements composition, applied by the
   loader before this view is read. *)
let effective_config ~allows layers =
  List.fold_left
    (fun merged layer ->
      Merge.merge_toml_values merged
        (normalized_layer_values ~allows (L.effective_values layer)))
    (T.Table []) (enabled_layers_low_to_high layers)

(* ---------- origins (state.rs origins_with_path_filter) ---------- *)

(* Field origins for the merged view: dotted leaf path ->
   metadata of the highest-precedence enabled layer that set
   it.  [include_path] filters on the original TOML segments
   before dotted formatting.  Structured-feature toggle leaves
   record the toggle-field path (and, for guardianv2 /
   network_proxy / send_message_to_user_async, their own path)
   via record_origins.  tui.status_line_provider and
   network-proxy credential provider paths are retained only
   when they survive into the effective config, because a
   higher layer can displace them without writing the path. *)
let origins_with_path_filter ~allows ~include_path layers =
  let provider_paths = ref [ "features.network_proxy.credentials." ] in
  let origins =
    List.fold_left
      (fun origins layer ->
        let config =
          normalized_layer_values ~allows (L.effective_values layer)
        in
        (match T.get "profiles" config with
         | Some (T.Table profiles) ->
             provider_paths :=
               !provider_paths
               @ List.map
                   (fun (name, _) ->
                     Printf.sprintf
                       "profiles.%s.features.network_proxy.credentials."
                       name)
                   profiles
         | _ -> ());
        Fingerprint.record_origins ~include_path
          ~meta:(metadata_of_layer layer) config origins)
      [] (enabled_layers_low_to_high layers)
  in
  let needs_effective_origin path =
    path = "tui.status_line_provider"
    || String.starts_with ~prefix:"tui.status_line_provider." path
    || List.exists
         (fun prefix -> String.starts_with ~prefix path)
         !provider_paths
  in
  if
    List.exists (fun (path, _) -> needs_effective_origin path) origins
  then
    match List.rev (enabled_layers_low_to_high layers) with
    | [] -> origins
    | top :: _ ->
        let effective_origins =
          Fingerprint.record_origins ~include_path
            ~meta:(metadata_of_layer top)
            (effective_config ~allows layers) []
        in
        List.filter
          (fun (path, _) ->
            (not (needs_effective_origin path))
            || List.mem_assoc path effective_origins)
          origins
  else origins

let origins ~allows layers =
  origins_with_path_filter ~allows ~include_path:(fun _ -> true) layers

(* Full flattened leaf keys of a config value, sorted: the key
   set config/read origins are drawn from. *)
let flattened_leaf_keys value =
  Fingerprint.record_origins ~include_path:(fun _ -> true) ~meta:() value []
  |> List.map fst |> List.sort String.compare

(* ---------- config/read origins shaping ---------- *)

(* config_read_response origins: empty when exclude_origins,
   otherwise stack origins minus exact-requirement paths,
   minus apps.* (replaced by the connectors apps origins,
   injected), minus packaged-defaults attributions. *)
let config_read_origins ~allows ~exclude_origins ~exact_requirement
    ~apps_origins layers =
  if exclude_origins then []
  else
    let origins =
      origins_with_path_filter ~allows
        ~include_path:(fun segments -> exact_requirement segments = None)
        layers
    in
    let origins =
      List.filter
        (fun (path, _) -> not (String.starts_with ~prefix:"apps." path))
        origins
    in
    let origins =
      List.fold_left
        (fun acc (path, meta) -> (path, meta) :: List.remove_assoc path acc)
        origins apps_origins
    in
    List.filter
      (fun (_, meta) ->
        match meta.name with L.Packaged_defaults _ -> false | _ -> true)
      origins

(* Layers for config/read includeLayers: high-to-low, packaged
   defaults omitted, each with precise version. *)
let config_read_layers layers =
  all_layers_high_to_low layers
  |> List.filter (fun (layer : L.config_layer) ->
         match layer.name with L.Packaged_defaults _ -> false | _ -> true)
  |> List.map layer_with_version

(* ---------- key paths / merge (config_manager_service.rs) ---------- *)

type merge_strategy = Replace | Upsert

type write_error = { code : string; message : string }

let write_error code message = { code; message }

let validation_error message =
  write_error "configValidationError" message

(* parse_key_path: split on dots outside quoted segments;
   quoted segments may backslash-escape punctuation.  Bare
   segments stay permissive (sample@catalog). *)
let parse_key_path path =
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  if String.for_all is_space path then Error "keyPath must not be empty"
  else
    let n = String.length path in
    let rec go i segment quoted segments =
      if i >= n then
        if quoted then Error "unterminated quoted keyPath segment"
        else if segment = "" then Error "keyPath segments must not be empty"
        else Ok (List.rev (segment :: segments))
      else
        match path.[i] with
        | '"' when segment = "" && not quoted -> go (i + 1) segment true segments
        | '"' when quoted -> go (i + 1) segment false segments
        | '\\' when quoted ->
            if i + 1 >= n then Error "unterminated escape in keyPath"
            else go (i + 2) (segment ^ String.make 1 path.[i + 1]) quoted segments
        | '.' when not quoted ->
            if segment = "" then Error "keyPath segments must not be empty"
            else go (i + 1) "" false (segment :: segments)
        | '"' -> Error "invalid quoted keyPath segment"
        | c -> go (i + 1) (segment ^ String.make 1 c) quoted segments
    in
    go 0 "" false []

(* writable_key_path: parse, then exact-requirement readonly. *)
let writable_key_path ~exact_requirement key_path =
  match parse_key_path key_path with
  | Error message -> Error (validation_error message)
  | Ok segments -> (
      match exact_requirement segments with
      | Some field ->
          Error
            (write_error "configRequirementReadonly"
               (Printf.sprintf
                  "`%s` is managed by requirements and cannot be changed"
                  field))
      | None -> Ok segments)

let value_at_path root segments =
  let rec go value = function
    | [] -> Some value
    | segment :: rest -> (
        match value with
        | T.Table entries -> (
            match List.assoc_opt segment entries with
            | Some child -> go child rest
            | None -> None)
        | T.Array items -> (
            match int_of_string_opt segment with
            | Some index when index >= 0 && index < List.length items ->
                go (List.nth items index) rest
            | _ -> None)
        | _ -> None)
  in
  go root segments

(* shell_environment_filter_entry (merge.rs): case-insensitive
   pattern lookup under shell_environment_policy.filters. *)
let shell_environment_filter_entry root segments =
  match segments with
  | [ "shell_environment_policy"; "filters"; pattern ] -> (
      match T.get_path [ "shell_environment_policy"; "filters" ] root with
      | Some (T.Table entries) ->
          let wanted = String.lowercase_ascii pattern in
          List.find_opt
            (fun (candidate, _) ->
              String.lowercase_ascii candidate = wanted)
            entries
      | _ -> None)
  | _ -> None

let value_at_semantic_path root segments =
  match shell_environment_filter_entry root segments with
  | Some (_, value) -> Some value
  | None -> (
      match value_at_path root segments with
      | Some _ as value -> value
      | None -> (
          match List.rev segments with
          | field :: rev_parents ->
              let parents = List.rev rev_parents in
              if Merge.structured_feature_toggle_field parents <> Some field
              then None
              else (
                match value_at_path root parents with
                | Some (T.Boolean _ as feature) -> Some feature
                | _ -> None)
          | [] -> None))

let sparse_overlay segments value =
  List.fold_right
    (fun segment acc -> T.Table [ (segment, acc) ])
    segments value

let shell_env_representation_from_path = function
  | "shell_environment_policy" :: field :: _ -> (
      match field with
      | "filters" -> Some Merge.Filters
      | "exclude" | "include_only" -> Some Merge.Legacy
      | _ -> None)
  | _ -> None

let shell_env_representation_from_edit segments value =
  match segments with
  | [ "shell_environment_policy" ] ->
      Merge.shell_env_representation_of_policy value
  | _ -> shell_env_representation_from_path segments

let shell_environment_policy_representation_switch root segments value =
  let current =
    match T.get "shell_environment_policy" root with
    | Some policy -> Merge.shell_env_representation_of_policy policy
    | None -> None
  in
  match (current, shell_env_representation_from_edit segments value) with
  | Some current, Some edited -> current <> edited
  | _ -> false

let structured_feature_depth segments =
  let depth =
    match segments with
    | "profiles" :: _ :: _ :: _ :: _ -> Some 4
    | _ :: _ :: _ -> Some 2
    | _ -> None
  in
  match depth with
  | Some depth
    when Merge.is_structured_feature_path
           (List.filteri (fun i _ -> i < depth) segments) ->
      Some depth
  | _ -> None

let credential_providers_path segments =
  match segments with
  | "features" :: "network_proxy" :: "credentials" :: _ -> true
  | _ -> false

let rec set_at_path root segments value =
  match (root, segments) with
  | _, [] -> value
  | T.Table entries, segment :: rest ->
      let child =
        Option.value (List.assoc_opt segment entries) ~default:(T.Table [])
      in
      let child = set_at_path child rest value in
      if List.mem_assoc segment entries then
        T.Table
          (List.map
             (fun (k, v) -> if k = segment then (k, child) else (k, v))
             entries)
      else T.Table (entries @ [ (segment, child) ])
  | _, segment :: rest ->
      T.Table [ (segment, set_at_path (T.Table []) rest value) ]

let rec clear_at_path root segments =
  match (root, segments) with
  | T.Table entries, [ last ] ->
      ( T.Table (List.remove_assoc last entries),
        List.mem_assoc last entries )
  | T.Table entries, segment :: rest -> (
      match List.assoc_opt segment entries with
      | None -> (root, false)
      | Some child ->
          let child, changed = clear_at_path child rest in
          ( T.Table
              (List.map
                 (fun (k, v) -> if k = segment then (k, child) else (k, v))
                 entries),
            changed ))
  | _ -> (root, false)

(* apply_merge: null clears; structured-feature bool/table
   preservation and upsert table/credential/shell-env switches
   merge a sparse overlay; otherwise replace at the path,
   creating table parents (a non-table parent is replaced). *)
let apply_merge root segments value strategy =
  match value with
  | None ->
      if segments = [] then Error "keyPath must not be empty"
      else Ok (clear_at_path root segments)
  | Some value ->
      if segments = [] then Error "keyPath must not be empty"
      else
        let preserves_structured =
          match structured_feature_depth segments with
          | None -> false
          | Some depth -> (
              let feature_path =
                List.filteri (fun i _ -> i < depth) segments
              in
              match value_at_path root feature_path with
              | Some (T.Boolean _) ->
                  List.length segments > depth
                  || (match value with T.Table _ -> true | _ -> false)
              | Some (T.Table _) ->
                  List.length segments = depth
                  && (match value with T.Boolean _ -> true | _ -> false)
              | _ -> false)
        in
        if
          preserves_structured
          || (strategy = Upsert
              && (credential_providers_path segments
                  || shell_environment_policy_representation_switch root
                       segments value
                  || (match
                        (value_at_path root segments, value)
                      with
                      | Some (T.Table _), T.Table _ -> true
                      | _ -> false)))
        then Ok (Merge.merge_toml_values root (sparse_overlay segments value), true)
        else
          let changed = value_at_path root segments <> Some value in
          Ok (set_at_path root segments value, changed)

(* ---------- credential provider edits ---------- *)

let providers_path = [ "features"; "network_proxy"; "credentials" ]

let providers_of config = value_at_path config providers_path

type credential_provider_edits = {
  mutable definitions : T.value;
  mutable displaced_provider_ids : string list;
}

let credential_edits_new config =
  {
    definitions =
      Option.value (providers_of config) ~default:(T.Table []);
    displaced_provider_ids = [];
  }

let config_edit_at_path config segments =
  match value_at_path config segments with
  | Some value -> Edit.Set_path { segments; value }
  | None -> Edit.Clear_path { segments }

let credential_apply_provider_merge edits config segments value strategy =
  let on_providers_path =
    let rec prefix path expected =
      match (path, expected) with
      | _, [] -> true
      | [], _ -> false
      | x :: xs, y :: ys -> x = y && prefix xs ys
    in
    prefix segments providers_path
  in
  if not on_providers_path then
    match apply_merge config segments value strategy with
    | Ok (config, _) -> Ok config
    | Error message -> Error message
  else
    let previous_ids =
      if strategy = Upsert && value <> None then
        match providers_of config with
        | Some (T.Table entries) -> List.map fst entries
        | _ -> []
      else []
    in
    let overlay =
      Option.map (fun value -> sparse_overlay segments value) value
    in
    let restored_ids =
      match overlay with
      | Some overlay -> (
          match providers_of overlay with
          | Some (T.Table updates) ->
              List.filter_map
                (fun (id, update) ->
                  if
                    strategy = Upsert
                    && T.get "env" update <> None
                    && T.get id edits.definitions <> None
                    && T.get id edits.definitions
                       <> (match providers_of config with
                           | Some current -> T.get id current
                           | None -> None)
                  then Some id
                  else None)
                updates
          | _ -> [])
      | None -> []
    in
    let definitions_result =
      if List.length segments > List.length providers_path then
        let rest =
          List.filteri
            (fun i _ -> i >= List.length providers_path)
            segments
        in
        match apply_merge edits.definitions rest value strategy with
        | Ok (definitions, _) -> Ok definitions
        | Error message -> Error message
      else
        let update =
          match value with
          | None -> None
          | Some value ->
              let rest =
                List.filteri
                  (fun i _ -> i >= List.length segments)
                  providers_path
              in
              value_at_path value rest
        in
        match update with
        | Some update ->
            if strategy = Upsert then
              Ok (Merge.merge_toml_values edits.definitions update)
            else Ok update
        | None ->
            if
              value = None
              || (strategy = Replace
                  && not
                       (match value with
                        | Some (T.Boolean _) -> true
                        | _ -> false))
            then Ok (T.Table [])
            else Ok edits.definitions
    in
    match definitions_result with
    | Error message -> Error message
    | Ok definitions ->
        edits.definitions <- definitions;
        let config_result =
          if restored_ids <> [] then
            match overlay with
            | Some overlay ->
                let overlay =
                  List.fold_left
                    (fun overlay id ->
                      match T.get id edits.definitions with
                      | Some definition ->
                          if
                            not
                              (List.mem id edits.displaced_provider_ids)
                          then
                            edits.displaced_provider_ids <-
                              id :: edits.displaced_provider_ids;
                          set_at_path overlay (providers_path @ [ id ])
                            definition
                      | None -> overlay)
                    overlay restored_ids
                in
                Ok (Merge.merge_toml_values config overlay)
            | None -> Ok config
          else
            match apply_merge config segments value strategy with
            | Ok (config, _) -> Ok config
            | Error message -> Error message
        in
        (match config_result with
         | Error message -> Error message
         | Ok config ->
             List.iter
               (fun id ->
                 let present =
                   match providers_of config with
                   | Some (T.Table entries) -> List.mem_assoc id entries
                   | _ -> false
                 in
                 if
                   (not present)
                   && not (List.mem id edits.displaced_provider_ids)
                 then
                   edits.displaced_provider_ids <-
                     id :: edits.displaced_provider_ids)
               previous_ids;
             Ok config)

(* CredentialProviderEdits::apply: merge, then a SetPath /
   ClearPath persistence edit when the persisted subtree
   actually changed (whole shell-env policy on a
   representation switch). *)
let credential_apply edits config segments value strategy =
  let persist_segments =
    match (strategy, value) with
    | Upsert, Some value
      when shell_environment_policy_representation_switch config segments
             value ->
        [ "shell_environment_policy" ]
    | _ -> segments
  in
  let original = value_at_path config persist_segments in
  match credential_apply_provider_merge edits config segments value strategy with
  | Error message -> Error (validation_error message)
  | Ok config ->
      if original = value_at_path config persist_segments then
        Ok (config, None)
      else Ok (config, Some (config_edit_at_path config persist_segments))

let credential_remapping_edits edits config =
  edits.displaced_provider_ids |> List.sort String.compare
  |> List.map (fun id -> config_edit_at_path config (providers_path @ [ id ]))

(* ---------- override metadata ---------- *)

let override_message (source : L.config_layer_source) =
  match source with
  | L.Packaged_defaults { file } ->
      Printf.sprintf "Overridden by packaged defaults: %s" file
  | L.Mdm { domain; _ } ->
      Printf.sprintf "Overridden by managed policy (MDM): %s" domain
  | L.System { file } ->
      Printf.sprintf "Overridden by managed config (system): %s" file
  | L.Enterprise_managed { name; _ } ->
      Printf.sprintf "Overridden by enterprise-managed config: %s" name
  | L.Project { dot_codex_folder } ->
      Printf.sprintf "Overridden by project config: %s/%s" dot_codex_folder
        L.config_toml_file
  | L.Session_flags -> "Overridden by session flags"
  | L.User { file; _ } ->
      Printf.sprintf "Overridden by user config: %s" file
  | L.Legacy_managed_config_toml_from_file { file } ->
      Printf.sprintf "Overridden by legacy managed_config.toml: %s" file
  | L.Legacy_managed_config_toml_from_mdm ->
      "Overridden by legacy managed configuration from MDM"

type overridden_metadata = {
  message : string;
  overriding_layer : config_layer_metadata;
  effective_value : T.value option;
}

let find_effective_layer layers segments =
  if credential_providers_path segments then
    let _, origin =
      List.fold_left
        (fun (merged, origin) layer ->
          let previous = value_at_path merged segments in
          let merged = Merge.merge_toml_values merged layer.L.config in
          if
            value_at_path layer.L.config segments <> None
            || previous <> value_at_path merged segments
          then (merged, Some (metadata_of_layer layer))
          else (merged, origin))
        (T.Table [], None) (enabled_layers_low_to_high layers)
    in
    origin
  else
    enabled_layers_high_to_low layers
    |> List.find_map (fun layer ->
           if value_at_semantic_path layer.L.config segments <> None then
             Some (metadata_of_layer layer)
           else
             let layer_representation =
               match T.get "shell_environment_policy" layer.L.config with
               | Some policy ->
                   Merge.shell_env_representation_of_policy policy
               | None -> None
             in
             match
               ( layer_representation,
                 shell_env_representation_from_path segments )
             with
             | Some layer_rep, Some edit_rep when edit_rep <> layer_rep ->
                 Some (metadata_of_layer layer)
             | _ -> None)

(* compute_override_metadata; otel redaction of the effective
   value is injected ([redact_otel] over the otel subtree). *)
let compute_override_metadata ~redact_otel layers effective segments =
  match active_user_layer layers with
  | None -> None
  | Some user_layer ->
      let user_value = value_at_semantic_path user_layer.L.config segments in
      let effective_value = value_at_semantic_path effective segments in
      if user_value <> None && user_value = effective_value then None
      else if user_value = None && effective_value = None then None
      else
        match find_effective_layer layers segments with
        | None -> None
        | Some overriding ->
            if
              L.precedence overriding.name
              <= L.precedence user_layer.L.name
            then None
            else
              let effective_value =
                match segments with
                | "otel" :: rest -> (
                    match T.get "otel" effective with
                    | Some otel -> value_at_path (redact_otel otel) rest
                    | None -> None)
                | _ -> effective_value
              in
              Some
                {
                  message = override_message overriding.name;
                  overriding_layer = overriding;
                  effective_value;
                }

let first_overridden_edit ~redact_otel layers effective edits =
  List.find_map
    (compute_override_metadata ~redact_otel layers effective)
    edits

(* ---------- write decision (apply_edits / persist_user_edits) ---------- *)

type write_status = Write_ok | Write_ok_overridden

type write_response = {
  status : write_status;
  version : string;
  file_path : string;
  overridden_metadata : overridden_metadata option;
  user_config : T.value;
  config_edits : Edit.config_edit list;
  parsed_segments : string list list;
}

(* validate_config: typed decode is injected; the approval
   "untrusted" rejection is config-owned wording. *)
let approval_untrusted_error config =
  match T.get "approval_policy" config with
  | Some (T.String "untrusted") ->
      Some
        "approval_policy = \"untrusted\" is no longer supported; remove \
         this setting"
  | _ -> None

(* The pure decision half of apply_edits + persist_user_edits.
   Injected: [exact_requirement] (requirements), [check_provider]
   (requirements model-provider check), [validate_shell_env]
   (sparse-overlay filter validation), [validate_candidate]
   (validate_config + typed decode + feature requirements over
   the candidate user config and written features),
   [validate_effective] (validate_config + credential remapping
   over the updated stack), [redact_otel], [allows] (feature
   policy), [strict_config].  The caller loads layers, creates
   the empty user layer when absent, persists [config_edits]
   via ConfigEditsBuilder, and reloads. *)
let apply_edits_decision ~allows ~strict_config ~exact_requirement
    ~check_provider ~validate_shell_env ~validate_candidate
    ~validate_effective ~redact_otel ~layers ~allowed_path ~provided_path
    ~expected_version ~edits =
  if provided_path <> allowed_path then
    Error
      (write_error "configLayerReadonly"
         "Only writes to the user config are allowed")
  else
    match active_user_layer layers with
    | None ->
        Error
          (write_error "userLayerNotFound"
             "user layer not found in updated layers")
    | Some user_layer ->
        let user_version = version_for_toml user_layer.L.config in
        if
          match expected_version with
          | Some expected -> expected <> user_version
          | None -> false
        then
          Error
            (write_error "configVersionConflict"
               "Configuration was modified since last read. Fetch latest \
                version and retry.")
        else
          let credential_edits = credential_edits_new user_layer.L.config in
          let rec process user_config written_features parsed_segments
              config_edits = function
            | [] ->
                Ok
                  ( user_config,
                    written_features,
                    List.rev parsed_segments,
                    List.rev config_edits )
            | (key_path, value, strategy) :: rest -> (
                match writable_key_path ~exact_requirement key_path with
                | Error e -> Error e
                | Ok segments ->
                    let segments =
                      if value = None || strategy = Upsert then
                        match
                          shell_environment_filter_entry user_config segments
                        with
                        | Some (pattern, _) ->
                            List.mapi
                              (fun i segment ->
                                if i = 2 then pattern else segment)
                              segments
                        | None -> segments
                      else segments
                    in
                    let selection_error =
                      match (value, segments) with
                      | Some (T.String id), [ "model_provider" ] ->
                          check_provider id
                      | Some _, [ "profile" ] ->
                          Some
                            (validation_error
                               "`profile` is a legacy config selector and \
                                can no longer be written; use `--profile \
                                <name>` with `<name>.config.toml` instead")
                      | Some _, "profiles" :: _ ->
                          Some
                            (validation_error
                               "`profiles` contains legacy config profile \
                                tables and can no longer be written; use \
                                `--profile <name>` with \
                                `<name>.config.toml` instead")
                      | _ -> None
                    in
                    match selection_error with
                    | Some e -> Error e
                    | None ->
                        let preserves_network_proxy =
                          value = None
                          && Merge.is_structured_feature_path segments
                          && (match List.rev segments with
                              | "network_proxy" :: _ -> true
                              | _ -> false)
                          &&
                          let has_broker config =
                            match value_at_path config segments with
                            | Some (T.Table feature) ->
                                List.mem_assoc "credential_broker" feature
                                || List.mem_assoc "credentials" feature
                            | _ -> false
                          in
                          has_broker user_config
                          || ((not (has_broker user_layer.L.config))
                              && has_broker
                                   (effective_config ~allows layers))
                        in
                        let value =
                          if preserves_network_proxy then
                            Some (T.Boolean false)
                          else value
                        in
                        let shell_env_error =
                          match (strategy, value, segments) with
                          | Upsert, Some value, "shell_environment_policy" :: _
                            -> (
                              match
                                validate_shell_env
                                  (sparse_overlay segments value)
                              with
                              | Ok () -> None
                              | Error message ->
                                  Some
                                    (validation_error
                                       (Printf.sprintf
                                          "Invalid configuration: %s"
                                          message)))
                          | _ -> None
                        in
                        match shell_env_error with
                        | Some e -> Error e
                        | None ->
                            let toggle_field =
                              match
                                Merge.structured_feature_toggle_field segments
                              with
                              | Some field
                                when (match value with
                                      | Some (T.Boolean _) -> true
                                      | Some (T.Table [ (key, _) ])
                                        when strategy = Upsert ->
                                          key = field
                                      | _ -> false) ->
                                  Some field
                              | _ -> None
                            in
                            let written_features =
                              match segments with
                              | "features" :: feature :: _ ->
                                  if List.mem feature written_features then
                                    written_features
                                  else feature :: written_features
                              | [ "features" ] -> (
                                  match value with
                                  | Some (T.Table table) ->
                                      List.fold_left
                                        (fun acc (key, _) ->
                                          if List.mem key acc then acc
                                          else key :: acc)
                                        written_features table
                                  | _ -> written_features)
                              | _ -> written_features
                            in
                            match
                              credential_apply credential_edits user_config
                                segments value strategy
                            with
                            | Error e -> Error e
                            | Ok (user_config, edit) ->
                                let segments =
                                  match toggle_field with
                                  | Some field -> segments @ [ field ]
                                  | None -> segments
                                in
                                process user_config written_features
                                  (segments :: parsed_segments)
                                  (match edit with
                                   | Some edit -> edit :: config_edits
                                   | None -> config_edits)
                                  rest)
          in
          match process user_layer.L.config [] [] [] edits with
          | Error e -> Error e
          | Ok (user_config, written_features, parsed_segments, config_edits)
            ->
              let config_edits =
                config_edits
                @ credential_remapping_edits credential_edits user_config
              in
              (* hooks state trusted_hash split on persistence *)
              let user_config, config_edits =
                match
                  T.get_path [ "hooks"; "state" ] user_config
                with
                | Some (T.Table states) ->
                    List.fold_left
                      (fun (config, edits) (key, state) ->
                        match state with
                        | T.Table fields -> (
                            match List.assoc_opt "trusted_hash" fields with
                            | Some (T.String hash) -> (
                                match String.index_opt hash '/' with
                                | Some slash ->
                                    let declaration =
                                      String.sub hash 0 slash
                                    in
                                    let content =
                                      String.sub hash (slash + 1)
                                        (String.length hash - slash - 1)
                                    in
                                    let config =
                                      set_at_path config
                                        [ "hooks"; "state"; key; "trusted_hash" ]
                                        (T.String declaration)
                                    in
                                    let config =
                                      set_at_path config
                                        [
                                          "hooks";
                                          "state";
                                          key;
                                          "trusted_content_hash";
                                        ]
                                        (T.String content)
                                    in
                                    ( config,
                                      edits
                                      @ [
                                          Edit.Set_path
                                            {
                                              segments =
                                                [
                                                  "hooks";
                                                  "state";
                                                  key;
                                                  "trusted_hash";
                                                ];
                                              value = T.String declaration;
                                            };
                                          Edit.Set_path
                                            {
                                              segments =
                                                [
                                                  "hooks";
                                                  "state";
                                                  key;
                                                  "trusted_content_hash";
                                                ];
                                              value = T.String content;
                                            };
                                        ] )
                                | None -> (config, edits))
                            | _ -> (config, edits))
                        | _ -> (config, edits))
                      (user_config, config_edits) states
                | _ -> (user_config, config_edits)
              in
              let _, blocked =
                Extensions.filter_feature_settings ~allows user_config
              in
              let blocked_error =
                List.find_map
                  (fun key ->
                    if strict_config || List.mem key written_features then
                      Some
                        (validation_error
                           (Printf.sprintf
                              "The host does not allow `features.%s`." key))
                    else None)
                  blocked
              in
              (match blocked_error with
               | Some e -> Error e
               | None -> (
                   match
                     validate_candidate ~user_config ~written_features
                       ~parsed_segments
                   with
                   | Error message ->
                       Error
                         (validation_error
                            (Printf.sprintf "Invalid configuration: %s"
                               message))
                   | Ok () ->
                       let updated_layers =
                         List.map
                           (fun (layer : L.config_layer) ->
                             if layer == user_layer then
                               { layer with config = user_config }
                             else layer)
                           layers
                       in
                       let effective =
                         effective_config ~allows updated_layers
                       in
                       match
                         validate_effective ~user_config ~effective
                           ~updated_layers
                       with
                       | Error message ->
                           Error
                             (validation_error
                                (Printf.sprintf "Invalid configuration: %s"
                                   message))
                       | Ok () ->
                           let overridden =
                             first_overridden_edit ~redact_otel
                               updated_layers effective parsed_segments
                           in
                           Ok
                             {
                               status =
                                 (match overridden with
                                  | Some _ -> Write_ok_overridden
                                  | None -> Write_ok);
                               version = version_for_toml user_config;
                               file_path = provided_path;
                               overridden_metadata = overridden;
                               user_config;
                               config_edits;
                               parsed_segments;
                             }))

(* ---------- config/read response shaping ----------
   config_read_response (app-server config_manager_service):
   allow_login_shell defaults to true in the effective
   config, and otel exporter header values are masked in
   both the effective config and every included layer
   (otel_config::redact_otel_exporter_headers, placeholder
   "[redacted]").  includeLayers=false answers layers=null,
   true answers config_read_layers above (cfg-266). *)

let config_read_allow_login_shell_default config =
  match config with
  | T.Table entries ->
      if List.mem_assoc "allow_login_shell" entries then config
      else T.Table (entries @ [ ("allow_login_shell", T.Boolean true) ])
  | other -> other

let redact_otel_exporter_headers otel =
  let redact_exporter = function
    | T.Table variants ->
        T.Table
          (List.map
             (fun (variant, config) ->
               match config with
               | T.Table fields ->
                   ( variant,
                     T.Table
                       (List.map
                          (fun (field, value) ->
                            if field = "headers" then
                              match value with
                              | T.Table headers ->
                                  ( field,
                                    T.Table
                                      (List.map
                                         (fun (name, _) ->
                                           (name, T.String "[redacted]"))
                                         headers) )
                              | _ -> (field, value)
                            else (field, value))
                          fields) )
               | _ -> (variant, config))
             variants)
    | other -> other
  in
  match otel with
  | T.Table entries ->
      T.Table
        (List.map
           (fun (field, value) ->
             if
               field = "exporter" || field = "trace_exporter"
               || field = "metrics_exporter"
             then (field, redact_exporter value)
             else (field, value))
           entries)
  | other -> other

(* Apply the otel mask to a whole config/layer table. *)
let redact_config_otel config =
  match config with
  | T.Table entries ->
      T.Table
        (List.map
           (fun (field, value) ->
             if field = "otel" then
               (field, redact_otel_exporter_headers value)
             else (field, value))
           entries)
  | other -> other

(* One-call config/read assembly for the appserver dispatch
   (cfg-259/266): effective config with the allow_login_shell
   default and otel redaction applied, shaped origins, and
   layers (None when includeLayers=false, redacted per layer
   when true).  Appserver currently answers layers=[] and
   must not re-derive the redaction/default steps. *)
type config_read_parts = {
  read_effective : T.value;
  read_origins : (string * config_layer_metadata) list;
  read_layers : L.config_layer list option;
}

let config_read_parts ~allows ~include_layers ~exclude_origins
    ~exact_requirement ~apps_origins layers =
  {
    read_effective =
      effective_config ~allows layers
      |> config_read_allow_login_shell_default |> redact_config_otel;
    read_origins =
      config_read_origins ~allows ~exclude_origins ~exact_requirement
        ~apps_origins layers;
    read_layers =
      (if include_layers then
         Some
           (List.map
              (fun (layer : L.config_layer) ->
                { layer with
                  config = redact_config_otel layer.config })
              (config_read_layers layers))
       else None);
  }
