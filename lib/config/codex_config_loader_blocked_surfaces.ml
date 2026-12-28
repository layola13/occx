(* Blocked-surface deepening round (2026-12-24): semantic 1:1
   transcription of the fourteen upstream config-crate unit cases
   the completeness registry carried as blocked, where the
   production surface did not exist yet in this library:

   - strict_config.rs config_error_from_ignored_toml_fields<T>:
     the unknown-TUI-field round-trip applies only when T is
     exactly ConfigToml (TypeId check), never for a wrapped
     Box<ConfigToml> or a generic map target; unknown feature
     keys are rejected for every target.
   - strict_config.rs ignored_config_warning(config,
     requirements): unknown fields of the merged effective
     config attributed to every layer carrying the path, plus
     unknown fields of each original requirements layer
     (requirements schema, array-element paths, the three
     managed-network spellings, permissions.network inspected
     separately, cloud auth requirements stripped first).
   - loader/mod.rs thread-config layers inserted by precedence
     above the CLI session-flags layer; state.rs
     with_memory_preference + the --no-read-memories managed
     policy check; LoaderOverrides
     ignore_user_and_project_exec_policy_rules carried on the
     stack.
   - loader/local.rs LocalConfigLayers / LocalTomlLayerStack
     projection (selector tree, non-table ancestor blockers
     preserved, cloud insertion index recomputed) and
     load_local_config_layers raw-path loading (system, user,
     trusted project, legacy managed; system requirements +
     legacy requirements reinterpretation).
   - loader/mod.rs + layer_io.rs Windows arms: ProgramData
     OpenAI\Codex system dir, system config.toml suffix,
     default CODEX_HOME/managed_config.toml ignored with the
     deprecation warning, has_local_managed_configuration
     ignoring the legacy file on Windows.
   - diagnostics.rs first_layer_config_error_from_entries:
     layers without raw TOML are re-read from their current
     file and decoded through the layer's effective values
     (a project status_line_provider is ignored, not an
     error).

   Copy complete first; wording/keys verbatim where upstream
   surfaces them. *)

module T = Codex_toml
module LS = Codex_config_layer_source
module D = Codex_config_diagnostics
module Req = Codex_config_requirements
module Merge = Codex_config_merge
module Ty = Codex_config_toml_types
module Thread = Codex_config_thread_scoped_config

(* ---------- filesystem helpers (native POSIX host) ---------- *)

let read_file_opt path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let contents = really_input_string ic len in
    close_in ic;
    Some contents
  with Sys_error _ | End_of_file -> None

let file_exists path = Sys.file_exists path

let is_directory path =
  try (Unix.lstat path).Unix.st_kind = Unix.S_DIR
  with Unix.Unix_error _ -> false

let canonical path = try Unix.realpath path with Unix.Unix_error _ -> path

let normalize_lexical path =
  let absolute = String.length path > 0 && path.[0] = '/' in
  let segments =
    List.fold_left
      (fun acc segment ->
        match segment with
        | "" | "." -> acc
        | ".." -> (
            match List.rev acc with [] -> [] | _ :: rest -> List.rev rest)
        | name -> acc @ [ name ])
      [] (String.split_on_char '/' path)
  in
  (if absolute then "/" else "") ^ String.concat "/" segments

let join_path base component =
  if String.length component > 0 && component.[0] = '/' then
    normalize_lexical component
  else normalize_lexical (base ^ "/" ^ component)

let parent_path path =
  let path = normalize_lexical path in
  match String.rindex_opt path '/' with
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)
  | None -> None

let dirname path = Option.value (parent_path path) ~default:"."

let ancestors_inclusive path =
  let rec go acc current =
    match parent_path current with
    | None -> current :: acc
    | Some parent when parent = current -> current :: acc
    | Some parent -> go (current :: acc) parent
  in
  go [] (normalize_lexical path)

(* ---------- strict_config.rs: generic ignored-field targets ---------- *)

(* The three target shapes the upstream tests instantiate:
   ConfigToml itself, Box<ConfigToml> (TypeId differs, so the
   flattened-TUI round-trip is skipped while serde_ignored and
   the feature-key check still run), and a generic
   BTreeMap<String, BTreeMap<String, i32>> (no config schema at
   all: only shape/type errors surface). *)
type ignored_fields_target =
  | Config_toml_target
  | Boxed_config_toml_target
  | Generic_string_int_map_target

let unknown_feature_paths value =
  let feature_paths prefix = function
    | Some (T.Table fields) ->
        List.filter_map
          (fun (key, _) ->
            if Codex_config_toml_field_tables.is_known_feature_key key then
              None
            else Some (prefix @ [ key ]))
          fields
    | _ -> []
  in
  match value with
  | T.Table entries ->
      feature_paths [ "features" ] (List.assoc_opt "features" entries)
      @ (match List.assoc_opt "profiles" entries with
        | Some (T.Table profiles) ->
            List.concat_map
              (fun (name, profile) ->
                feature_paths
                  [ "profiles"; name; "features" ]
                  (T.get "features" profile))
              profiles
        | _ -> [])
  | _ -> []

let unknown_field_error_of_paths ~path ~contents = function
  | [] -> None
  | path_segments :: _ ->
      Some
        {
          D.path;
          range = D.range_for_key_path contents path_segments;
          message =
            Printf.sprintf "unknown configuration field `%s`"
              (String.concat "." path_segments);
        }

(* BTreeMap<String, BTreeMap<String, i32>> decode: every value
   must be a table of integers; unknown keys do not exist. *)
let generic_map_error ~path ~contents value =
  let type_error segments expected actual =
    Some
      {
        D.path;
        range = D.value_range_for_key_path contents segments;
        message =
          Printf.sprintf "invalid type: %s, expected %s" actual expected;
      }
  in
  let kind = function
    | T.String s -> Printf.sprintf "string \"%s\"" s
    | T.Integer i -> Printf.sprintf "integer `%Ld`" i
    | T.Float f -> Printf.sprintf "float `%g`" f
    | T.Boolean b -> Printf.sprintf "boolean `%b`" b
    | T.Datetime (s, _) -> Printf.sprintf "datetime `%s`" s
    | T.Array _ -> "sequence"
    | T.Table _ -> "map"
  in
  match value with
  | T.Table entries ->
      List.find_map
        (fun (key, inner) ->
          match inner with
          | T.Table fields ->
              List.find_map
                (fun (sub, leaf) ->
                  match leaf with
                  | T.Integer _ -> None
                  | other -> type_error [ key; sub ] "i32" (kind other))
                fields
          | other -> type_error [ key ] "a map" (kind other))
        entries
  | other -> type_error [] "a map" (kind other)

(* config_error_from_ignored_toml_fields<T>: ignored paths
   first, then (exact ConfigToml only) unknown TUI paths, then
   unknown feature paths.  The TUI flatten consumes unknown
   [tui] keys invisibly to serde_ignored, so for every other
   target those keys are not errors; the library's
   unknown_field_paths already folds the TUI round-trip in, so
   the boxed arm drops the [tui.*] paths it would not see. *)
let config_error_from_ignored_toml_fields target ~path ~contents =
  match T.parse contents with
  | Error e -> Some (D.config_error_of_toml ~path e)
  | Ok value -> (
      match target with
      | Generic_string_int_map_target ->
          generic_map_error ~path ~contents value
      | Config_toml_target -> D.unknown_field_error ~path ~contents value
      | Boxed_config_toml_target ->
          let ignored =
            D.unknown_field_paths value
            |> List.filter (function "tui" :: _ -> false | _ -> true)
          in
          (match unknown_field_error_of_paths ~path ~contents ignored with
          | Some _ as error -> error
          | None ->
              unknown_field_error_of_paths ~path ~contents
                (unknown_feature_paths value)))

(* ---------- strict_config.rs: requirements unknown fields ---------- *)

(* NetworkRequirementsToml fields (config_requirements.rs). *)
let network_requirements_fields =
  [
    "enabled";
    "http_port";
    "socks_port";
    "allow_upstream_proxy";
    "transparent_tcp";
    "dangerously_allow_non_loopback_proxy";
    "dangerously_allow_all_unix_sockets";
    "domains";
    "review_domains";
    "managed_allowed_domains_only";
    "unix_sockets";
    "allow_local_binding";
    "header_injections";
  ]

(* NetworkHeaderInjectionToml fields. *)
let network_header_injection_fields =
  [ "host"; "methods"; "path_prefixes"; "headers" ]

(* WorkspaceAnnouncementToml fields. *)
let workspace_announcement_fields =
  [ "id"; "message"; "title"; "button_label" ]

let unknown_in_table prefix known = function
  | T.Table fields ->
      List.filter_map
        (fun (key, _) ->
          if List.mem key known then None else Some (prefix @ [ key ]))
        fields
  | _ -> []

let unknown_in_array_of_tables prefix known = function
  | T.Array items ->
      List.concat
        (List.mapi
           (fun index item ->
             unknown_in_table (prefix @ [ string_of_int index ]) known item)
           items)
  | _ -> []

(* Unknown paths inside one managed-network table, under any of
   its spellings: the table's own typo keys plus unknown keys
   of each header_injections element.  domains/unix_sockets
   are pattern maps and stay open. *)
let network_unknown_paths prefix value =
  unknown_in_table prefix network_requirements_fields value
  @ (match T.get "header_injections" value with
    | Some injections ->
        unknown_in_array_of_tables
          (prefix @ [ "header_injections" ])
          network_header_injection_fields injections
    | None -> [])

(* serde_ignored paths for ConfigRequirementsToml: unknown
   top-level keys (deny_unknown_fields declaration set plus
   serde aliases), unknown workspace_announcements element
   keys, and unknown managed-network keys under the network /
   network_proxy / experimental_network spellings.
   permissions is a flattened profile map, so its unknown
   network keys are inspected separately by the caller exactly
   as upstream does. *)
let requirements_unknown_field_paths value =
  match value with
  | T.Table entries ->
      let top =
        List.filter_map
          (fun (key, _) ->
            if List.mem key Req.config_requirements_toml_fields then None
            else Some [ key ])
          entries
      in
      let announcements =
        match List.assoc_opt "workspace_announcements" entries with
        | Some announcements ->
            unknown_in_array_of_tables [ "workspace_announcements" ]
              workspace_announcement_fields announcements
        | None -> []
      in
      let networks =
        List.concat_map
          (fun spelling ->
            match List.assoc_opt spelling entries with
            | Some network -> network_unknown_paths [ spelling ] network
            | None -> [])
          [ "network"; "network_proxy"; "experimental_network" ]
      in
      top @ announcements @ networks
  | _ -> []

(* strip_cloud_auth_requirements (requirements_layers/layer.rs):
   enterprise-managed (cloud) layers cannot set the local-only
   auth requirements; they are removed before inspection. *)
let local_only_auth_requirements =
  [
    "allowed_login_methods";
    "allowed_chatgpt_workspaces";
    "cli_auth_credentials_store";
    "chatgpt_base_url";
  ]

let strip_cloud_auth_requirements source value =
  match (source, value) with
  | Req.Enterprise_managed _, T.Table entries ->
      T.Table
        (List.filter
           (fun (key, _) -> not (List.mem key local_only_auth_requirements))
           entries)
  | _ -> value

(* Path presence with array-index segments, mirroring the
   try_fold attribution walk in ignored_config_warning. *)
let value_at_path path value =
  List.fold_left
    (fun current segment ->
      match current with
      | None -> None
      | Some (T.Array items) -> (
          match int_of_string_opt segment with
          | Some index -> List.nth_opt items index
          | None -> None)
      | Some table -> T.get segment table)
    (Some value) path

(* ignored_config_warning(config, requirements): BTreeSet of
   (source label, path) over the merged effective config's
   unknown fields attributed to each carrying layer, plus each
   requirements layer's unknown fields under
   "requirements (<source>)".  Rendering (count, first three,
   hints) is D.ignored_config_warning. *)
let ignored_config_warning_with_requirements ~layers ~requirements =
  let effective = LS.effective_config layers in
  let config_fields =
    D.unknown_field_paths effective
    |> List.concat_map (fun path ->
           layers
           |> List.filter (fun (layer : LS.config_layer) ->
                  value_at_path path layer.config <> None)
           |> List.map (fun (layer : LS.config_layer) ->
                  ( LS.format_config_layer_source layer.name
                      LS.config_toml_file,
                    path )))
  in
  let requirements_fields =
    List.concat_map
      (fun (entry : Req.requirements_layer_entry) ->
        match T.parse entry.contents with
        | Error _ -> []
        | Ok raw ->
            let value = strip_cloud_auth_requirements entry.source raw in
            let label =
              Printf.sprintf "requirements (%s)"
                (Req.requirement_source_to_string entry.source)
            in
            let own =
              List.map
                (fun path -> (label, path))
                (requirements_unknown_field_paths value)
            in
            (* The flattened permissions deserializer consumes
               unknown network keys; inspect that table
               separately to retain the typo diagnostics. *)
            let permissions_network =
              match T.get_path [ "permissions"; "network" ] value with
              | Some network ->
                  List.map
                    (fun path -> (label, path))
                    (network_unknown_paths [ "permissions"; "network" ]
                       network)
              | None -> []
            in
            own @ permissions_network)
      requirements
  in
  let fields =
    List.sort_uniq
      (fun (source_a, path_a) (source_b, path_b) ->
        match String.compare source_a source_b with
        | 0 -> compare path_a path_b
        | order -> order)
      (config_fields @ requirements_fields)
  in
  D.ignored_config_warning fields

(* ---------- config stack: thread layers, memory, exec rules ---------- *)

(* ConfigLayerStack carry-flags the loader sets after assembly
   (state.rs): the exec-policy rule skip marker and the layer
   list itself, low to high precedence. *)
type config_stack = {
  layers : LS.config_layer list;
  ignore_user_and_project_exec_policy_rules : bool;
}

let make_stack ?(ignore_user_and_project_exec_policy_rules = false) layers =
  {
    layers = LS.sort_layers layers;
    ignore_user_and_project_exec_policy_rules;
  }

let stack_effective_config stack = LS.effective_config stack.layers

let stack_layers_high_to_low stack = List.rev stack.layers

let stack_with_exec_policy_rules_ignored stack ignored =
  { stack with ignore_user_and_project_exec_policy_rules = ignored }

(* loader/mod.rs: thread-config layers are inserted by
   precedence after the CLI session-flags layer, so a session
   thread layer (SessionFlags precedence) lands above the CLI
   overrides and wins on conflicting keys.  An empty session
   config produces no layer. *)
let insert_thread_config_layers layers sources =
  List.fold_left
    (fun layers source ->
      match Thread.thread_config_source_to_layer source with
      | None -> layers
      | Some config ->
          LS.insert_layer_by_precedence layers
            (LS.make_layer LS.Session_flags config))
    layers sources

let stack_with_thread_config_layers stack sources =
  {
    stack with
    layers = insert_thread_config_layers stack.layers sources;
  }

(* MemoriesToml declaration order (types.rs); the positional
   (seq) form maps array elements onto these fields. *)
let memories_toml_fields =
  [
    "version";
    "dual_write";
    "disable_on_external_context";
    "generate_memories";
    "use_memories";
    "dedicated_tools";
    "max_raw_memories_for_consolidation";
    "max_unused_days";
    "max_rollout_age_days";
    "max_rollouts_per_startup";
    "min_rollout_idle_hours";
    "min_rate_limit_remaining_percent";
    "extract_model";
    "consolidation_model";
    "consolidation_service_tier";
  ]

(* MemoriesToml::try_from a non-table effective value: the
   positional struct form.  A table effective value starts
   from the default (siblings already merge normally). *)
let memories_table_of_effective effective =
  match T.get "memories" effective with
  | Some (T.Array items) ->
      let rec zip fields items =
        match (fields, items) with
        | field :: fields, item :: items -> (field, item) :: zip fields items
        | _ -> []
      in
      Ok (T.Table (zip memories_toml_fields items))
  | Some (T.Table _) | None -> Ok (T.Table [])
  | Some v ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected struct MemoriesToml for `memories`"
           (T.unexpected v))

let set_table_field key value = function
  | T.Table entries ->
      T.Table
        ((key, value) :: List.filter (fun (k, _) -> k <> key) entries)
  | other -> other

(* state.rs with_memory_preference: overlay the full memories
   table (positional siblings preserved) with use_memories
   onto the highest session-flags layer, or a new session
   layer when none exists; then, for --no-read-memories,
   verify no higher-priority (managed) layer still requires
   memory reads. *)
let with_memory_preference stack use_memories =
  let effective = stack_effective_config stack in
  match memories_table_of_effective effective with
  | Error _ as error -> error
  | Ok memories ->
      let preference =
        T.Table
          [
            ( "memories",
              set_table_field "use_memories" (T.Boolean use_memories)
                memories );
          ]
      in
      let session_index =
        let rec find index = function
          | [] -> None
          | (layer : LS.config_layer) :: rest ->
              let found = find (index + 1) rest in
              if
                found = None && layer.name = LS.Session_flags
                && not (LS.is_disabled layer)
              then Some index
              else found
        in
        find 0 stack.layers
      in
      let layers_result =
        match session_index with
        | Some index ->
            let layer = List.nth stack.layers index in
            let masked =
              match T.get "memories" layer.config with
              | Some (T.Table _) | None -> false
              | Some _ -> (
                  match T.get "memories" effective with
                  | Some (T.Table _) -> true
                  | _ -> false)
            in
            if masked then
              Error
                "a higher-priority config layer replaces the memories CLI \
                 override. Write that override as a table before adding \
                 --read-memories or --no-read-memories"
            else
              Ok
                (List.mapi
                   (fun i (existing : LS.config_layer) ->
                     if i = index then
                       LS.make_layer LS.Session_flags
                         (Merge.merge_toml_values existing.config preference)
                     else existing)
                   stack.layers)
        | None ->
            Ok
              (LS.insert_layer_by_precedence stack.layers
                 (LS.make_layer LS.Session_flags preference))
      in
      (match layers_result with
      | Error _ as error -> error
      | Ok layers ->
          let stack = { stack with layers } in
          if use_memories then Ok stack
          else
            let effective = stack_effective_config stack in
            let effective_use =
              match T.get_path [ "memories"; "use_memories" ] effective with
              | Some (T.Boolean value) -> Some value
              | _ -> (
                  (* positional form surviving above the session
                     layer (managed): decode it the same way *)
                  match memories_table_of_effective effective with
                  | Ok table -> (
                      match T.get "use_memories" table with
                      | Some (T.Boolean value) -> Some value
                      | _ -> None)
                  | Error _ -> None)
            in
            if effective_use = Some false then Ok stack
            else
              Error
                "managed configuration requires memory reads and prevents \
                 --no-read-memories")

(* ---------- loader/local.rs: LocalConfigLayers ---------- *)

type 'source local_toml_layer = {
  source : 'source;
  base_dir : string;
  toml : T.value;
}

type 'source local_toml_layer_stack = {
  layers : 'source local_toml_layer list;
  cloud_insertion_index : int;
}

type local_config_layers = {
  config : LS.config_layer_source local_toml_layer_stack;
  requirements : Req.requirement_source local_toml_layer_stack;
}

(* SelectorNode: a trie of requested paths; a terminal node
   (empty remaining path) selects the whole subtree. *)
type selector_node = {
  terminal : bool;
  children : (string * selector_node) list;
}

let empty_selector = { terminal = false; children = [] }

let rec selector_insert node = function
  | [] -> { terminal = true; children = [] }
  | segment :: rest ->
      if node.terminal then node
      else
        let child =
          Option.value (List.assoc_opt segment node.children)
            ~default:empty_selector
        in
        {
          terminal = false;
          children =
            (segment, selector_insert child rest)
            :: List.remove_assoc segment node.children;
        }

let selector_of_paths paths =
  List.fold_left selector_insert empty_selector paths

(* project_toml_value: a non-table ancestor is preserved whole
   so it can still override (block) lower layers. *)
let rec project_toml_value value selector =
  if selector.terminal then value
  else
    match value with
    | T.Table entries ->
        T.Table
          (List.filter_map
             (fun (key, child) ->
               match List.assoc_opt key selector.children with
               | None -> None
               | Some child_selector ->
                   Some (key, project_toml_value child child_selector))
             entries)
    | other -> other

let project_toml value selector =
  let projected = project_toml_value value selector in
  if (not selector.terminal) && projected = T.Table [] then None
  else Some projected

(* LocalTomlLayerStack::project: retain only the requested
   paths, drop layers that project to nothing, and recompute
   the cloud insertion index over the survivors that sat
   before it. *)
let project_local_stack stack paths =
  let selectors = selector_of_paths paths in
  let layers, cloud_insertion_index =
    List.fold_left
      (fun (kept, cloud_index) (index, layer) ->
        match project_toml layer.toml selectors with
        | None -> (kept, cloud_index)
        | Some toml ->
            let cloud_index =
              if index < stack.cloud_insertion_index then cloud_index + 1
              else cloud_index
            in
            (kept @ [ { layer with toml } ], cloud_index))
      ([], 0)
      (List.mapi (fun index layer -> (index, layer)) stack.layers)
  in
  { layers; cloud_insertion_index }

let project_local_config_layers layers ~config_paths ~requirements_paths =
  {
    config = project_local_stack layers.config config_paths;
    requirements = project_local_stack layers.requirements requirements_paths;
  }

(* load_local_config_layers_with_overrides (executor-local
   subset): fixed local sources, raw TOML (relative paths are
   NOT resolved; base_dir records where they resolve), cloud /
   profile / session / thread layers excluded.  Project
   discovery and trust use the merged system + user + legacy
   managed snapshot; only trusted project layers are returned
   (disabled layers are skipped), with the project-local
   denylist stripped.  Requirements are the system
   requirements.toml (when present) followed by the legacy
   managed_config.toml reinterpretation. *)
let load_local_config_layers ~codex_home ~cwd ~system_config_path
    ~system_requirements_path ~managed_config_path =
  let read_toml_opt path =
    match read_file_opt path with
    | None -> Ok None
    | Some contents -> (
        match T.parse contents with
        | Ok value -> Ok (Some value)
        | Error e -> Error e.message)
  in
  let required_layer path =
    match read_toml_opt path with
    | Ok (Some value) -> Ok value
    | Ok None -> Ok (T.Table [])
    | Error _ as error -> error
  in
  let ( let* ) = Result.bind in
  let* system_toml = required_layer system_config_path in
  let* user_toml =
    required_layer (join_path codex_home LS.config_toml_file)
  in
  let* managed_toml = read_toml_opt managed_config_path in
  let* system_requirements_toml = read_toml_opt system_requirements_path in
  (* discovery snapshot: system, user, then managed wins *)
  let discovery =
    let merged = Merge.merge_toml_values system_toml user_toml in
    match managed_toml with
    | Some managed -> Merge.merge_toml_values merged managed
    | None -> merged
  in
  let markers =
    match T.get "project_root_markers" discovery with
    | Some (T.Array items) ->
        List.filter_map
          (function T.String marker -> Some marker | _ -> None)
          items
    | _ -> [ ".git" ]
  in
  let cwd = normalize_lexical cwd in
  let project_root =
    ancestors_inclusive cwd |> List.rev
    |> List.find_opt (fun dir ->
           List.exists
             (fun marker -> file_exists (join_path dir marker))
             markers)
    |> Option.value ~default:cwd
  in
  (* trust decision for the project root (exact key, then
     canonical key, then the closest ancestor key) *)
  let trust_level =
    match T.get "projects" discovery with
    | Some (T.Table projects) ->
        let level_of key =
          match List.assoc_opt key projects with
          | Some entry -> (
              match T.get "trust_level" entry with
              | Some (T.String level) -> Ty.trust_level_of_string level
              | _ -> None)
          | None -> None
        in
        let candidates =
          project_root :: canonical project_root
          :: ancestors_inclusive cwd
        in
        List.find_map level_of candidates
    | _ -> None
  in
  let trusted = trust_level = Some Ty.Trusted in
  let project_layers =
    if not trusted then Ok []
    else
      (* dirs from project_root down to cwd, root first *)
      let dirs =
        ancestors_inclusive cwd
        |> List.filter (fun dir ->
               dir = project_root
               || String.length dir > String.length project_root
                  && String.sub dir 0 (String.length project_root + 1)
                     = project_root ^ "/")
      in
      List.fold_left
        (fun acc dir ->
          let* layers = acc in
          let dot_codex = join_path dir ".codex" in
          let file = join_path dot_codex LS.config_toml_file in
          match read_toml_opt file with
          | Ok None -> Ok layers
          | Ok (Some toml) ->
              Ok
                (layers
                @ [
                    {
                      source =
                        LS.Project { dot_codex_folder = dot_codex };
                      base_dir = dot_codex;
                      toml = LS.strip_project_local_denylist toml;
                    };
                  ])
          | Error _ as error -> error)
        (Ok []) dirs
  in
  let* project_layers = project_layers in
  let config_layers =
    [
      {
        source = LS.System { file = system_config_path };
        base_dir = dirname system_config_path;
        toml = system_toml;
      };
      {
        source =
          LS.User
            {
              file = join_path codex_home LS.config_toml_file;
              profile = None;
            };
        base_dir = codex_home;
        toml = user_toml;
      };
    ]
    @ project_layers
    @ (match managed_toml with
      | Some toml ->
          [
            {
              source =
                LS.Legacy_managed_config_toml_from_file
                  { file = managed_config_path };
              base_dir = dirname managed_config_path;
              toml;
            };
          ]
      | None -> [])
  in
  let requirements_layers =
    (match system_requirements_toml with
    | Some toml ->
        [
          {
            source =
              Req.System_requirements_toml
                { file = system_requirements_path };
            base_dir = dirname system_requirements_path;
            toml;
          };
        ]
    | None -> [])
    @ (match managed_toml with
      | Some legacy ->
          [
            {
              source =
                Req.Legacy_managed_config_toml_from_file
                  { file = managed_config_path };
              base_dir = dirname managed_config_path;
              toml = Req.legacy_requirements_value legacy;
            };
          ]
      | None -> [])
  in
  (* local.rs: discovery validates the same network declarations as
     startup by composing the broker-projected requirements layers
     (features.network_proxy / credential_masking, the
     feature_requirements aliases, and the whole experimental_network
     / network_proxy / permissions.network tables); a mixed or
     reserved network declaration fails here with the canonical
     composition error, before any project layer is returned. *)
  let broker_requirements =
    project_local_stack
      {
        layers = requirements_layers;
        cloud_insertion_index =
          (if system_requirements_toml <> None then 1 else 0);
      }
      [
        [ "features"; "network_proxy" ];
        [ "features"; "credential_masking" ];
        [ "feature_requirements"; "network_proxy" ];
        [ "feature_requirements"; "credential_masking" ];
        [ "experimental_network" ];
        [ "network_proxy" ];
        [ "permissions"; "network" ];
      ]
  in
  let* () =
    match
      Req.compose_requirements ~hostname:None
        (List.map
           (fun layer ->
             {
               Req.source = layer.source;
               contents = T.to_string layer.toml;
               base_dir = Some layer.base_dir;
             })
           broker_requirements.layers)
    with
    | Ok _ -> Ok ()
    | Error e -> Error (Req.composition_error_to_string e)
  in
  Ok
    {
      config = { layers = config_layers; cloud_insertion_index = 1 };
      requirements =
        {
          layers = requirements_layers;
          cloud_insertion_index =
            (if system_requirements_toml <> None then 1 else 0);
        };
    }

(* ---------- Windows arms (loader/mod.rs + layer_io.rs) ---------- *)

type platform = Unix_platform | Windows_platform | Macos_platform

let default_program_data_dir_windows = "C:\\ProgramData"

let windows_join base component =
  if base = "" then component
  else if base.[String.length base - 1] = '\\' then base ^ component
  else base ^ "\\" ^ component

(* windows_codex_system_dir: ProgramData known folder (or the
   C:\ProgramData default when resolution fails) joined with
   OpenAI\Codex. *)
let windows_codex_system_dir ?program_data_dir () =
  let program_data =
    Option.value program_data_dir ~default:default_program_data_dir_windows
  in
  windows_join (windows_join program_data "OpenAI") "Codex"

let windows_system_config_toml_file ?program_data_dir () =
  windows_join (windows_codex_system_dir ?program_data_dir ()) "config.toml"

let windows_system_requirements_toml_file ?program_data_dir
    ?registry_requirements_path () =
  match registry_requirements_path with
  | Some path -> path
  | None ->
      windows_join
        (windows_codex_system_dir ?program_data_dir ())
        "requirements.toml"

let windows_path_ends_with path suffix =
  let n = String.length path and m = String.length suffix in
  n >= m && String.sub path (n - m) m = suffix

(* managed_config_default_path: /etc/codex/managed_config.toml
   on Unix; CODEX_HOME/managed_config.toml elsewhere (on
   Windows only checked so callers can warn it is ignored). *)
let managed_config_default_path ~platform ~codex_home =
  match platform with
  | Unix_platform -> "/etc/codex/managed_config.toml"
  | Windows_platform | Macos_platform ->
      join_path codex_home "managed_config.toml"

type managed_config_decision = {
  (* path actually loaded as the legacy managed layer *)
  load_path : string option;
  startup_warnings : string list;
}

(* load_config_layers_internal Windows arm: with no explicit
   managed_config_path override the default
   CODEX_HOME/managed_config.toml is ignored (never loaded,
   never reinterpreted as requirements) and, when the file
   exists, the deprecation warning is emitted.  An explicit
   override path is loaded normally on every platform. *)
let managed_config_decision ~platform ~codex_home ~managed_config_path =
  match managed_config_path with
  | Some path -> { load_path = Some path; startup_warnings = [] }
  | None -> (
      let default_path = managed_config_default_path ~platform ~codex_home in
      match platform with
      | Windows_platform ->
          {
            load_path = None;
            startup_warnings =
              (if file_exists default_path then
                 [
                   Printf.sprintf
                     "Ignoring deprecated managed config file at %s; \
                      CODEX_HOME/managed_config.toml is no longer supported \
                      on Windows. Use \
                      %%ProgramData%%\\OpenAI\\Codex\\requirements.toml for \
                      enforced settings or config.toml for defaults."
                     default_path;
                 ]
               else []);
          }
      | Unix_platform | Macos_platform ->
          { load_path = Some default_path; startup_warnings = [] })

(* has_local_managed_configuration_with_system_requirements_path:
   on Windows the legacy CODEX_HOME file does not count; the
   system requirements file (and macOS managed preferences)
   do.  Existence only; nothing is parsed. *)
let has_local_managed_configuration ~platform ~codex_home
    ~system_requirements_path ?(macos_managed_preferences = false) () =
  let legacy_counts =
    match platform with
    | Windows_platform -> false
    | Unix_platform | Macos_platform ->
        file_exists (managed_config_default_path ~platform ~codex_home)
  in
  legacy_counts || file_exists system_requirements_path
  || (platform = Macos_platform && macos_managed_preferences)

(* ---------- diagnostics.rs: first_layer_config_error_from_entries ---------- *)

(* config_path_for_layer (diagnostics.rs). *)
let config_path_for_layer (layer : LS.config_layer) =
  match layer.name with
  | LS.Packaged_defaults { file } -> Some file
  | LS.System { file } -> Some file
  | LS.User { file; _ } -> Some file
  | LS.Project { dot_codex_folder } ->
      Some (join_path dot_codex_folder LS.config_toml_file)
  | LS.Legacy_managed_config_toml_from_file { file } -> Some file
  | LS.Mdm _ | LS.Enterprise_managed _ | LS.Session_flags
  | LS.Legacy_managed_config_toml_from_mdm ->
      None

(* config_error_from_typed_toml_for_source, Config schema:
   decode the text through the layer's effective values, so a
   status_line_provider the layer may not set is ignored
   rather than diagnosed. *)
let typed_config_error ~path ~contents layer_name =
  match T.parse contents with
  | Error e -> Some (D.config_error_of_toml ~path e)
  | Ok raw ->
      let effective =
        LS.effective_values (LS.make_layer layer_name raw)
      in
      (match Ty.decode effective with
      | Ok _ -> None
      | Error e ->
          Some
            {
              D.path;
              range = D.value_range_for_key_path contents e.Ty.path;
              message = e.Ty.message;
            })

(* first_layer_error: enabled layers in the given order; raw
   TOML layers diagnose from their retained text under the
   layer source name, file layers are re-read from disk so
   the diagnostic uses the current file, not the snapshot the
   layer was built from.  Missing files are skipped. *)
let first_layer_config_error_from_entries layers =
  List.find_map
    (fun (layer : LS.config_layer) ->
      if LS.is_disabled layer then None
      else
        match layer.raw_toml with
        | Some contents ->
            typed_config_error
              ~path:
                (LS.format_config_layer_source layer.name
                   LS.config_toml_file)
              ~contents layer.name
        | None -> (
            match config_path_for_layer layer with
            | None -> None
            | Some path -> (
                match read_file_opt path with
                | None -> None
                | Some contents ->
                    typed_config_error ~path ~contents layer.name)))
    layers
