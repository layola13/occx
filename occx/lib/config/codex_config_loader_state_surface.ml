(* Loader/state/misc config surface transcription (completeness round,
   user redirect 2026-12-24: copy complete first).

   Upstream correspondence (52baeae): config/src/state.rs (origins,
   iterators, active user layer, with_user_config, session MCP
   replacement), skills_config.rs, hook_config.rs + protocol hooks
   handler shape, tui_config/types defaults, guardian.rs/guardian_policy.rs,
   project_trust.rs, loader/mod.rs project sanitization + legacy
   backfill, cloud_config_bundle.rs/cloud_config_layers.rs ordering,
   path_context.rs + filesystem_constraints.rs, permission_config.rs,
   plugin_edit.rs, constraint.rs/host_name.rs surfaces, config_toml.rs
   inline validations, mcp_ema.rs authority, mcp_header_helper.rs,
   model_provider_requirements.rs, test_support.rs enterprise ordering. *)

module T = Codex_toml
module LS = Codex_config_layer_source
module State = Codex_config_layer_stack_state
module Ext = Codex_config_extensions
module Merge = Codex_config_merge
module Req = Codex_config_requirements
module Shallow = Codex_config_shallow_pin_semantics
module Ema = Codex_config_ema_authority
module Hooks = Codex_config_hook_handler_config

let entries_of = function T.Table entries -> entries | _ -> []
let get key value = T.get key value
let err fmt = Printf.ksprintf (fun s -> Error s) fmt

(* Round 37: field errors spell the serde Unexpected value, as the
   requirements validator does (rounds 33-36). *)
let invalid_type value expected path =
  err "invalid type: %s, expected %s for `%s`" (T.unexpected value) expected
    path
let ( let* ) = Result.bind

(* ---------- skills_config.rs ---------- *)

(* bundled_skills_enabled_from_stack (skills_config.rs): the
   effective (merged low-to-high) config's [skills] table is
   strict-decoded as SkillsConfig; absent or malformed defaults
   to enabled, otherwise bundled.enabled (default enabled).
   A malformed field anywhere in the merged table therefore
   re-enables bundled skills even over a lower
   bundled.enabled = false. *)
let bundled_skills_enabled layers =
  let effective =
    List.fold_left Merge.merge_toml_values (T.Table []) layers
  in
  Ext.bundled_skills_enabled_of_effective effective

(* skill_config_rules_from_stack (skills_config.rs) over the
   supplied layers low-to-high (the caller supplies only User /
   SessionFlags layers, as upstream filters by layer source):
   a layer whose [skills] table fails the strict decode is
   skipped whole (upstream warns and continues); entries apply
   in order and a later rule with the same selector replaces
   the earlier one at the later position. *)
let skill_rules_from_layers layers =
  List.fold_left
    (fun acc config ->
      match get "skills" config with
      | Some skills when Ext.skills_config_strictly_valid skills ->
          List.fold_left
            (fun acc rule ->
              List.filter
                (fun (r : Ext.skill_config_rule) ->
                  r.Ext.selector <> rule.Ext.selector)
                acc
              @ [ rule ])
            acc
            (Ext.skill_rules_of_config (Ext.decode_skills_config skills))
      | _ -> acc)
    [] layers

let skill_enabled rules ~path ~name =
  List.fold_left
    (fun acc rule ->
      match rule.Ext.selector with
      | Ext.By_path p when p = path -> rule.Ext.enabled
      | Ext.By_name n when n = name -> rule.Ext.enabled
      | _ -> acc)
    true rules

let catalog_layout_from_layers layers =
  let rec go = function
    | [] -> None
    | config :: rest -> (
        match T.get_path [ "skills"; "catalog_layout" ] config with
        | Some (T.String layout) -> Some layout
        | _ -> go rest)
  in
  go (List.rev layers)

let validate_catalog_layout layout =
  if List.mem layout [ "legacy"; "descriptions"; "descriptions_and_names" ]
  then Ok layout
  else err "unknown variant `%s` for catalog_layout" layout

(* ---------- hook_config.rs / protocol hooks ---------- *)

let hook_handler_types = [ "command"; "mcp_tool"; "prompt"; "agent" ]
let hook_failure_policies = [ "continue"; "block" ]

(* Typed handler decode (round 6): command/mcp_tool field shapes,
   onFailure continue|block, mcp_tool input representability. *)
let validate_hook_handler handler =
  Result.map (fun _ -> ()) (Hooks.decode_handler_toml handler)

let validate_hook_events events =
  List.fold_left
    (fun acc (event, groups) ->
      let* () = acc in
      if not (List.mem event Ext.hook_event_names) then
        err "unknown hook event `%s`" event
      else
        match groups with
        | T.Array groups ->
            List.fold_left
              (fun acc group ->
                let* () = acc in
                match get "hooks" group with
                | Some (T.Array handlers) ->
                    List.fold_left
                      (fun acc handler ->
                        let* () = acc in
                        let* () = validate_hook_handler handler in
                        match get "onFailure" handler with
                        | None -> Ok ()
                        | Some (T.String policy)
                          when List.mem policy hook_failure_policies ->
                            Ok ()
                        | Some _ ->
                            err "unknown hook failure policy")
                      (Ok ()) handlers
                | _ -> Ok ())
              (Ok ()) groups
        | _ -> err "hook event `%s` must be an array of matcher groups" event)
    (Ok ()) (entries_of events)

(* HooksFile: {description?, hooks: {...}} deny_unknown_fields; events
   outside the hooks object are rejected. *)
let decode_hooks_file raw =
  let* () =
    match
      List.find_opt
        (fun (k, _) -> not (List.mem k [ "description"; "hooks" ]))
        (entries_of raw)
    with
    | Some (k, _) ->
        err
          "unknown field `%s` in hooks file; hook events belong under \
           `hooks`"
          k
    | None -> Ok ()
  in
  let events = Option.value (get "hooks" raw) ~default:(T.Table []) in
  let* () = validate_hook_events events in
  let* _typed = Hooks.decode_hooks_file_toml raw in
  Ok
    {
      Ext.events = entries_of events;
      state = [];
    }

(* Windows command override accepts commandWindows and command_windows. *)
let hook_windows_command handler =
  match get "commandWindows" handler with
  | Some (T.String s) -> Some s
  | _ -> (
      match get "command_windows" handler with
      | Some (T.String s) -> Some s
      | _ -> None)

(* Serialized handler omits unset optional policies. *)
let hook_handler_serialized_fields handler =
  List.filter_map
    (fun key ->
      match get key handler with Some _ -> Some key | None -> None)
    [ "type"; "command"; "commandWindows"; "timeout"; "statusMessage";
      "additionalContextLimit"; "onFailure"; "server"; "tool"; "input" ]

(* ---------- tui config defaults (types.rs Tui) ---------- *)

(* types.rs Notifications (untagged): Enabled(bool) | Custom(Vec<String>);
   serde default is Enabled(true), so false must stay distinguishable. *)
type tui_notifications =
  | Notifications_enabled of bool
  | Notifications_custom of string list

type tui_config_view = {
  vim_mode : bool; (* vim_mode_default; serde default false *)
  animations : bool;
  show_tooltips : bool;
  show_server_version_notice : bool;
  auto_recap : bool;
  question_esc_back : bool;
  fullscreen_transcript : bool;
  collapse_turn_details : bool;
  alternate_screen : string;
  notifications : tui_notifications;
  notification_method : string;
  notification_condition : string;
  theme : string option;
  session_picker_view : string option;
  resume_cwd : string option;
  pet : string option;
  pet_anchor : string option;
  status_line_use_colors : bool;
  terminal_resize_reflow_max_rows : int64 option;
  max_conversation_width : int64 option;
  mouse_scroll_speed : float option;
  model_availability_nux : (string * int64) list;
}

let decode_tui_config raw =
  let tui = Option.value (get "tui" raw) ~default:(T.Table []) in
  let* pet_anchor =
    match get "pet_anchor" tui with
    | None -> Ok (Some "composer")
    | Some (T.String anchor)
      when List.mem anchor [ "composer"; "screen-bottom" ] ->
        Ok (Some anchor)
    | Some (T.String anchor) ->
        err
          "unknown variant `%s`, expected `composer` or `screen-bottom`"
          anchor
    | Some v -> invalid_type v "a string" "pet_anchor"
  in
  let* notification_condition =
    match get "notification_condition" tui with
    | None -> Ok "unfocused"
    | Some (T.String condition)
      when List.mem condition [ "always"; "unfocused" ] ->
        Ok condition
    | Some (T.String condition) ->
        err
          "unknown variant `%s`, expected `unfocused` or `always`"
          condition
    | Some v -> invalid_type v "a string" "notification_condition"
  in
  let enum_field key ~default variants =
    match get key tui with
    | None -> Ok default
    | Some (T.String value) when List.mem value variants -> Ok value
    | Some (T.String value) ->
        err "unknown variant `%s`, expected %s" value
          (String.concat " or "
             (List.map (fun variant -> "`" ^ variant ^ "`") variants))
    | Some v -> invalid_type v "a string" key
  in
  let* notification_method =
    enum_field "notification_method" ~default:"auto"
      [ "auto"; "osc9"; "osc777"; "bel" ]
  in
  let* alternate_screen =
    enum_field "alternate_screen" ~default:"auto"
      [ "auto"; "always"; "never" ]
  in
  let optional_enum_field key variants =
    match get key tui with
    | None -> Ok None
    | Some (T.String value) when List.mem value variants -> Ok (Some value)
    | Some (T.String value) ->
        err "unknown variant `%s`, expected %s" value
          (String.concat " or "
             (List.map (fun variant -> "`" ^ variant ^ "`") variants))
    | Some v -> invalid_type v "a string" key
  in
  let* session_picker_view =
    optional_enum_field "session_picker_view" [ "comfortable"; "dense" ]
  in
  let* resume_cwd = optional_enum_field "resume_cwd" [ "current"; "session" ] in
  let* notifications =
    match get "notifications" tui with
    | None -> Ok (Notifications_enabled true)
    | Some (T.Boolean enabled) -> Ok (Notifications_enabled enabled)
    | Some (T.Array items) ->
        let rec strings acc = function
          | [] -> Ok (Notifications_custom (List.rev acc))
          | T.String item :: rest -> strings (item :: acc) rest
          | _ :: _ ->
              err
                "data did not match any variant of untagged enum                  Notifications"
        in
        strings [] items
    | Some _ ->
        err "data did not match any variant of untagged enum Notifications"
  in
  (* types.rs Tui serde: bool/String fields reject wrong types
     instead of falling back to defaults, and
     deserialize_max_conversation_width is Option<u16> >= 20. *)
  let bool_field key ~default =
    match get key tui with
    | None -> Ok default
    | Some (T.Boolean value) -> Ok value
    | Some v -> invalid_type v "a boolean" key
  in
  let* vim_mode = bool_field "vim_mode_default" ~default:false in
  let* animations = bool_field "animations" ~default:true in
  let* show_tooltips = bool_field "show_tooltips" ~default:true in
  let* show_server_version_notice =
    bool_field "show_server_version_notice" ~default:true
  in
  let* auto_recap = bool_field "auto_recap" ~default:true in
  let* question_esc_back = bool_field "question_esc_back" ~default:true in
  let* fullscreen_transcript =
    bool_field "fullscreen_transcript" ~default:true
  in
  let* collapse_turn_details =
    bool_field "collapse_turn_details" ~default:true
  in
  let* status_line_use_colors =
    bool_field "status_line_use_colors" ~default:true
  in
  let optional_string_field key =
    match get key tui with
    | None -> Ok None
    | Some (T.String value) -> Ok (Some value)
    | Some v -> invalid_type v "a string" key
  in
  let* theme = optional_string_field "theme" in
  let* pet = optional_string_field "pet" in
  let* max_conversation_width =
    match get "max_conversation_width" tui with
    | None -> Ok None
    | Some (T.Integer columns) when columns >= 20L && columns <= 65535L ->
        Ok (Some columns)
    | Some (T.Integer columns) when columns >= 0L && columns < 20L ->
        err "tui.max_conversation_width must be at least 20 columns"
    | Some (T.Integer columns) ->
        err
          "invalid value: integer `%Ld`, expected an unsigned 16-bit \
           integer for `max_conversation_width`"
          columns
    | Some v ->
        invalid_type v "an unsigned 16-bit integer" "max_conversation_width"
  in
  Ok
    {
      vim_mode;
      animations;
      show_tooltips;
      show_server_version_notice;
      auto_recap;
      question_esc_back;
      fullscreen_transcript;
      collapse_turn_details;
      alternate_screen;
      notifications;
      notification_method;
      notification_condition;
      theme;
      session_picker_view;
      resume_cwd;
      pet;
      pet_anchor;
      status_line_use_colors;
      terminal_resize_reflow_max_rows =
        (match get "terminal_resize_reflow_max_rows" tui with
        | Some (T.Integer rows) -> Some rows
        | _ -> None);
      max_conversation_width;
      mouse_scroll_speed =
        (match get "mouse_scroll_speed" tui with
        | Some (T.Float speed) -> Some speed
        | Some (T.Integer speed) -> Some (Int64.to_float speed)
        | _ -> None);
      model_availability_nux =
        List.filter_map
          (fun (k, v) ->
            match v with T.Integer i -> Some (k, i) | _ -> None)
          (entries_of
             (Option.value (get "model_availability_nux" tui)
                ~default:(T.Table [])));
    }

(* ---------- guardian.rs ---------- *)

type guardian_policy_view = {
  scoring_enabled : bool;
  computer_use_review_required : bool;
  synchronous : bool;
}

(* Explicit catalog policy wins over the legacy switch; legacy scope
   applies only to models without a catalog policy; required models
   keep CUA allowance and disable all-tools scoring. *)
let guardian_resolve ~catalog_policy ~legacy_enabled ~model_required
    ~cua_opt_in ~feature_enabled =
  match catalog_policy with
  | Some policy -> policy
  | None ->
      let scoring = legacy_enabled && model_required in
      {
        scoring_enabled = scoring && feature_enabled;
        computer_use_review_required = model_required || cua_opt_in;
        synchronous = model_required;
      }

let guardian_disables_all_scoring ~required_models =
  required_models <> []

(* ---------- state.rs ---------- *)

let canonical_origin_key path =
  (* key_aliases.rs spellings attribute to the canonical key
     (origins are taken from the normalized layer values);
     ghost_snapshot serde aliases are not key aliases, so
     their origins keep the alias spelling *)
  let aliases =
    [
      ("agents.max_threads", "agents.max_concurrent_threads_per_session");
      ("features.multi_agent", "features.multi_agent_v2");
      ( "memories.no_memories_if_mcp_or_web_search",
        "memories.disable_on_external_context" );
      ("tui.whimsy", "tui.effects.starfield");
    ]
  in
  Option.value (List.assoc_opt path aliases) ~default:path

let origins_canonical stack =
  let table = State.origins stack in
  let result = Hashtbl.create 64 in
  Hashtbl.iter
    (fun path source ->
      Hashtbl.replace result (canonical_origin_key path) source)
    table;
  result

let active_user_layer stack =
  stack.State.layers |> List.rev
  |> List.find_opt (fun entry ->
         match entry.State.name with LS.User _ -> true | _ -> false)

let user_config_file stack =
  Option.bind (active_user_layer stack) (fun entry ->
      match entry.State.name with
      | LS.User { file; _ } -> Some file
      | _ -> None)

(* effective_user_config: user layers only, low-to-high merge. *)
let effective_user_config stack =
  List.fold_left
    (fun acc entry ->
      match entry.State.name with
      | LS.User _ when not (State.layer_is_disabled entry) ->
          Codex_config_merge.merge_toml_values acc entry.State.config
      | _ -> acc)
    (T.Table []) stack.State.layers

(* with_user_config: update the matching (base) user layer in place;
   the active profile layer is preserved.  Malformed shell policy in
   the replacement is rejected. *)
let with_user_config stack ~file config =
  let validate_shell =
    Codex_config_path_and_shell_env.validate_shell_environment_policy_filter_config
      config
  in
  match validate_shell with
  | Error _ as e -> e
  | Ok () ->
      Ok
        {
          stack with
          State.layers =
            List.map
              (fun entry ->
                match entry.State.name with
                | LS.User { file = f; profile = None } when f = file ->
                    { entry with State.config }
                | _ -> entry)
              stack.State.layers;
        }

(* Session MCP replacement: managed servers are restored when the
   session override is cleared; header-helper grants are checked. *)
let session_mcp_replacement ~inherited ~session =
  match session with
  | None -> inherited
  | Some session_servers ->
      let inherited_servers =
        entries_of
          (Option.value (get "mcp_servers" inherited)
             ~default:(T.Table []))
      in
      let merged =
        List.fold_left
          (fun acc (name, server) ->
            (name, server) :: List.filter (fun (k, _) -> k <> name) acc)
          inherited_servers (entries_of session_servers)
      in
      T.Table
        (("mcp_servers", T.Table merged)
        :: List.filter (fun (k, _) -> k <> "mcp_servers") (entries_of inherited))

let header_helper_grant_ok ~granted_servers server =
  List.mem server granted_servers

(* Enabled layers validate shell policy; disabled layers do not;
   only representation-sensitive fields are checked per layer. *)
let validate_layers_shell_policy layers =
  List.fold_left
    (fun acc entry ->
      let* () = acc in
      if State.layer_is_disabled entry then Ok ()
      else
        Codex_config_path_and_shell_env.validate_shell_environment_policy_filter_config
          entry.State.config)
    (Ok ()) layers

(* ---------- project_trust.rs ---------- *)

let normalize_project_key ~windows key =
  (* normalize_lookup_key (project_trust.rs): windows folds ASCII
     case only; posix is literal.  A trailing separator is not
     part of the key on either convention. *)
  let key = if windows then String.lowercase_ascii key else key in
  let rec strip key =
    let n = String.length key in
    if n > 1 && (key.[n - 1] = '/' || (windows && key.[n - 1] = '\\')) then
      strip (String.sub key 0 (n - 1))
    else key
  in
  strip key

(* Lookup order (project_trust.rs get_active_project_for_lookup
   over cwd then ancestors): for each candidate key, an exact
   entry for the normalized key wins; on windows, otherwise the
   smallest alias key that normalizes to it.  POSIX matching is
   case-sensitive. *)
(* ProjectTrustLookup::from_paths + get_active_project_for_lookup
   (project_trust.rs): cwd keys before repo-root keys, canonical
   spelling before original within each, windows ASCII-case-folded,
   posix case-sensitive; an entry without a trust level still
   wins over later keys.  [projects] values are trust levels. *)
let project_trust_lookup_from_paths ~windows ~cwd ~repo_root ~projects =
  let normalize key =
    if windows then String.lowercase_ascii key else key
  in
  let keys =
    List.concat_map
      (fun (original, canonical) ->
        let original = normalize original in
        let canonical =
          match canonical with
          | Some canonical -> normalize canonical
          | None -> original
        in
        if canonical <> original then [ canonical; original ]
        else [ original ])
      (cwd :: Option.to_list repo_root)
  in
  List.find_map
    (fun key ->
      match List.assoc_opt key projects with
      | Some _ as hit -> hit
      | None ->
          projects
          |> List.filter (fun (candidate, _) -> normalize candidate = key)
          |> List.sort (fun (a, _) (b, _) -> String.compare a b)
          |> function (_, trust) :: _ -> Some trust | [] -> None)
    keys

let project_trust_lookup ~windows ~projects ~cwd =
  let is_sep c = c = '/' || (windows && c = '\\') in
  let rec ancestors path =
    path
    ::
    (let rec find i =
       if i < 0 then None
       else if is_sep path.[i] then Some i
       else find (i - 1)
     in
     match find (String.length path - 1) with
     | Some 0 -> [ String.sub path 0 1 ]
     | Some i -> ancestors (String.sub path 0 i)
     | None -> [])
  in
  let find_for candidate =
    if not windows then List.assoc_opt candidate projects
    else
      let normalized = normalize_project_key ~windows candidate in
      match List.assoc_opt normalized projects with
      | Some _ as hit -> hit
      | None ->
          projects
          |> List.filter (fun (key, _) ->
                 normalize_project_key ~windows key = normalized)
          |> List.sort (fun (a, _) (b, _) -> String.compare a b)
          |> (function (_, trust) :: _ -> Some trust | [] -> None)
  in
  List.find_map find_for (ancestors cwd)

(* Project config sanitization is exactly loader/mod.rs
   sanitize_project_config with an unconfigured credential broker
   (round 6: the previous surface-local approximation stripped
   whole protected features and permission profiles that upstream
   keeps, and missed the guardianv3/multi_agent_v2/keymap rules).
   Broker-configured callers use
   Codex_config_shallow_pin_semantics.sanitize_project_config_broker
   directly, as the loader does. *)
let protected_project_features =
  [
    "respect_system_proxy";
    "system_proxy_fallback";
    "credential_masking";
    "guardianv3.shadow_enabled";
  ]

let sanitize_project_config config =
  Shallow.sanitize_project_config_broker ~broker:Shallow.Broker_unconfigured
    ~trusted_provider_env_keys:[] config

(* ---------- cloud_config_bundle / layers ---------- *)

(* Enterprise-managed fragments keep bucket order; cloud config sits
   between system and user; strict layers reject unknown fields and
   forged MCP upstream URLs. *)
let cloud_layer_order sources =
  List.stable_sort
    (fun a b -> compare (LS.precedence a) (LS.precedence b))
    sources

let strict_cloud_layer_check config =
  let* () =
    match T.get_path [ "mcp_servers" ] config with
    | Some servers ->
        List.fold_left
          (fun acc (name, server) ->
            let* () = acc in
            if get "upstream_url" server <> None then
              err
                "mcp_servers.%s.upstream_url cannot be set by a \
                 configuration layer"
                name
            else Ok ())
          (Ok ()) (entries_of servers)
    | None -> Ok ()
  in
  Ok ()

type 'a bundle_loader = {
  mutable cached : ('a, string) result option;
  load : unit -> ('a, string) result;
  mutable load_count : int;
}

let bundle_loader load = { cached = None; load; load_count = 0 }

let bundle_get loader =
  match loader.cached with
  | Some result -> result
  | None ->
      loader.load_count <- loader.load_count + 1;
      let result = loader.load () in
      loader.cached <- Some result;
      result

let bundle_refresh loader =
  loader.cached <- None;
  bundle_get loader

(* CloudConfigBundleLoader::from_getter: every get re-reads the
   shared latest result (clones share the cell); the default
   loader yields Ok None.  Distinct from the memoized loader
   above (shared_future_runs_once). *)
type 'a bundle_getter_loader = { getter : unit -> ('a, string) result }

let bundle_loader_from_getter getter = { getter }
let bundle_getter_clone loader = loader
let bundle_getter_get loader = loader.getter ()
let bundle_loader_default () = { getter = (fun () -> Ok None) }

(* Legacy speed denial normalization (cloud_config_bundle.rs
   into_layers): only the rbac-fast-mode fragment, only when it
   denies fast_mode, gains ultrafast_mode = false; every other
   fragment/value is untouched. *)
let normalize_legacy_speed_denial ~fragment_id config =
  if fragment_id <> "rbac-fast-mode" then config
  else
    match config with
    | T.Table entries -> (
        match List.assoc_opt "features" entries with
        | Some (T.Table features)
          when List.assoc_opt "fast_mode" features
               = Some (T.Boolean false) ->
            let features =
              ("ultrafast_mode", T.Boolean false)
              :: List.filter (fun (k, _) -> k <> "ultrafast_mode") features
            in
            T.Table
              (("features", T.Table features)
              :: List.filter (fun (k, _) -> k <> "features") entries)
        | _ -> config)
    | other -> other

(* ---------- path_context / filesystem constraints ---------- *)

let deny_read_pattern_valid pattern =
  (* reject ambiguous roots, streams, and glob syntax in facts;
     a windows drive root (C:\\ or C:/) is unambiguous, a colon
     anywhere else is a stream/ambiguous root *)
  let drive_root =
    String.length pattern >= 3
    && pattern.[1] = ':'
    && (pattern.[2] = '\\' || pattern.[2] = '/')
    && ((pattern.[0] >= 'A' && pattern.[0] <= 'Z')
       || (pattern.[0] >= 'a' && pattern.[0] <= 'z'))
  in
  let rec has_colon_from i =
    i < String.length pattern && (pattern.[i] = ':' || has_colon_from (i + 1))
  in
  (* UNC / verbatim roots carrying glob syntax in the root itself
     (\\\\*\\share, \\\\?\\C:\\private) are ambiguous *)
  let unc_root =
    String.length pattern >= 2
    && pattern.[0] = '\\' && pattern.[1] = '\\'
  in
  if pattern = "" then false
  else if unc_root then false
  else if drive_root then not (has_colon_from 2)
  else not (has_colon_from 0)

(* Glob metacharacters in the supplied base/home facts (not in the
   pattern itself, where globs are the point) make every denial
   under them ambiguous: literal denials reject metacharacters
   introduced by path facts (path_context_tests). *)
let deny_read_fact_has_glob fact =
  String.exists (fun c -> c = '*' || c = '?' || c = '[') fact

let resolve_deny_read ~base_dir ~home pattern =
  if pattern = "" then Error "empty deny_read pattern"
  else if not (deny_read_pattern_valid pattern) then
    Error "ambiguous deny_read pattern root or stream"
  else if pattern.[0] = '/' then Ok pattern
  else if String.length pattern >= 2 && String.sub pattern 0 2 = "~/" then
    match home with
    | Some home ->
        if deny_read_fact_has_glob home then
          Error "deny_read home directory contains glob syntax"
        else Ok (home ^ String.sub pattern 1 (String.length pattern - 1))
    | None -> Error "missing home directory for deny_read pattern"
  else if deny_read_fact_has_glob base_dir then
    Error "deny_read base directory contains glob syntax"
  else
    let relative =
      if String.length pattern >= 2 && String.sub pattern 0 2 = "./" then
        String.sub pattern 2 (String.length pattern - 2)
      else pattern
    in
    Ok (base_dir ^ "/" ^ relative)

(* ---------- permission_config.rs ---------- *)

let merge_legacy_permission_fields config =
  (* legacy sandbox_mode/approval fields translate to a permission
     profile selector without changing other sources *)
  match (get "sandbox_mode" config, get "default_permissions" config) with
  | Some (T.String mode), None ->
      let profile =
        match mode with
        | "read-only" -> ":read-only"
        | "workspace-write" -> ":workspace"
        | "danger-full-access" -> ":danger-full-access"
        | other -> other
      in
      T.Table
        (("default_permissions", T.String profile) :: entries_of config)
  | _ -> config

let permission_selector_precedence ~explicit ~legacy ~executor_available =
  match explicit with
  | Some selector -> selector
  | None -> (
      match legacy with
      | Some selector -> selector
      | None -> if executor_available then ":workspace" else ":read-only")

(* ---------- plugin_edit.rs ---------- *)

let set_user_plugin_enabled config plugin_id enabled =
  let plugins =
    entries_of (Option.value (get "plugins" config) ~default:(T.Table []))
  in
  let existing =
    entries_of
      (Option.value (List.assoc_opt plugin_id plugins) ~default:(T.Table []))
  in
  let entry =
    T.Table
      (("enabled", T.Boolean enabled)
      :: List.filter (fun (k, _) -> k <> "enabled") existing)
  in
  T.Table
    (("plugins",
      T.Table
        ((plugin_id, entry)
        :: List.filter (fun (k, _) -> k <> plugin_id) plugins))
    :: List.filter (fun (k, _) -> k <> "plugins") (entries_of config))

let clear_user_plugin config plugin_id =
  match get "plugins" config with
  | None -> config
  | Some plugins ->
      let kept =
        List.filter (fun (k, _) -> k <> plugin_id) (entries_of plugins)
      in
      if kept = [] then
        T.Table (List.filter (fun (k, _) -> k <> "plugins") (entries_of config))
      else
        T.Table
          (("plugins", T.Table kept)
          :: List.filter (fun (k, _) -> k <> "plugins") (entries_of config))

(* ---------- constraint.rs / host_name.rs ---------- *)

let normalize_fqdn_candidate hostname =
  let hostname = String.lowercase_ascii (String.trim hostname) in
  (* trim_end_matches('.'): every trailing dot goes *)
  let hostname =
    let rec strip s =
      if s <> "" && s.[String.length s - 1] = '.' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip hostname
  in
  if String.contains hostname '.' && hostname <> "" then Some hostname
  else None

(* ---------- config_toml.rs inline validations ---------- *)

let validate_thread_unload_delay config =
  match get "thread_unload_delay_secs" config with
  | None -> Ok ()
  | Some (T.Integer i) when i >= 0L -> Ok ()
  | Some _ ->
      err "thread_unload_delay_secs must be a nonnegative integer"

(* A TOML datetime deserializes as its string spelling
   (round 79), single and list-element alike; the comma
   check applies to the single spelling. *)
let forced_chatgpt_workspaces config =
  match get "forced_chatgpt_workspace_id" config with
  | None -> Ok []
  | Some (T.String s) | Some (T.Datetime (s, _)) ->
      if String.contains s ',' then
        err
          "forced_chatgpt_workspace_id must be a single workspace ID \
           string or a TOML list of strings; comma-separated strings \
           are not supported. Use `forced_chatgpt_workspace_id = \
           [\"123e4567-e89b-42d3-a456-426614174000\", \
           \"123e4567-e89b-42d3-a456-426614174001\"]` instead."
      else Ok [ s ]
  | Some (T.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (T.String s | T.Datetime (s, _)) :: rest -> go (s :: acc) rest
        | _ :: _ ->
            err "forced_chatgpt_workspace_id must be a TOML list of strings"
      in
      go [] items
  | Some _ -> err "forced_chatgpt_workspace_id must be a string or list"

let validate_bedrock_auth_command config =
  match T.get_path [ "model_providers"; "amazon-bedrock"; "auth"; "command" ] config with
  | Some (T.String command) when String.trim command = "" ->
      err "model_providers.amazon-bedrock: provider auth.command must not be empty"
  | _ -> Ok ()

let validate_gcp_credential_file config =
  match
    T.get_path [ "model_providers"; "gcp"; "auth"; "credential_file" ] config
  with
  | Some (T.String path) when path = "" || path.[0] <> '/' ->
      err "gcp credential_file must be an absolute path"
  | _ -> Ok ()

(* config_toml.rs effective_sandbox_mode(mode, platform, level):
   workspace-write on Windows with the sandbox disabled falls back
   to read-only; every other combination keeps the mode. *)
let sandbox_mode_for_executor ~mode ~platform ~level =
  if mode = "workspace-write" && platform = "windows" && level = "disabled"
  then "read-only"
  else mode

(* ---------- mcp_ema.rs authority ---------- *)

(* Delegates to Codex_config_ema_authority (round 6).  Layers are
   low-to-high, matching stack order everywhere else. *)
let ema_source_allowed source = not (Ema.is_project source)

let ema_registration_valid ~layers =
  let servers = Ema.effective_servers layers in
  Result.is_ok
    (Ema.validate_ema_auth_sources ~layers_low_to_high:layers ~servers)

let ema_credential_name ~user ~workspace ~issuer ~client_id =
  Ema.credential_name ~user_id:user ~workspace_id:workspace
    {
      Ema.issuer;
      client_id;
      client_secret = None;
      token_endpoint_auth_method = None;
    }

let xaa_opt_in_allowed source = ema_source_allowed source

(* ---------- mcp_header_helper.rs ---------- *)

let accepts_helper_grants = function
  | LS.User _ | LS.System _ | LS.Enterprise_managed _ | LS.Mdm _
  | LS.Legacy_managed_config_toml_from_file _
  | LS.Legacy_managed_config_toml_from_mdm ->
      true
  | LS.Packaged_defaults _ | LS.Project _ | LS.Session_flags -> false

(* resolve_http_headers_helper_env: the highest-priority entry that
   sets the helper path decides; it grants its variable list only
   when no higher entry displaced the grant (url or env-vars
   override), the entry is user/administrator config, and its URL
   matches the effective server URL.  A deciding entry without a
   variable list leaves env_vars unset (None); a displaced or
   untrusted grant revokes to Some []. *)
let resolve_http_headers_helper_env ~layers ~name ~url ~command =
  let rec go grant_displaced = function
    | [] -> None
    | (layer : LS.config_layer) :: rest -> (
        match
          Option.bind (T.get "mcp_servers" layer.config) (T.get name)
        with
        | None -> go grant_displaced rest
        | Some entry -> (
            let names = T.get "http_headers_helper_env_vars" entry in
            match T.get "http_headers_helper" entry with
            | None ->
                go
                  (grant_displaced || T.get "url" entry <> None
                  || names <> None)
                  rest
            | Some (T.String entry_command)
              when entry_command = command -> (
                match names with
                | Some (T.Array items) ->
                    let granted =
                      (not grant_displaced)
                      && accepts_helper_grants layer.name
                      && T.get "url" entry = Some (T.String url)
                    in
                    Some
                      (if granted then
                         List.filter_map
                           (function T.String n -> Some n | _ -> None)
                           items
                       else [])
                | _ -> None)
            | Some _ -> None))
  in
  go false (List.rev layers)

(* validate_http_headers_helper_grants: a non-empty variable list
   needs user/administrator config specifying URL, absolute helper
   path and valid names in the same entry; an empty list needs no
   authorization. *)
let validate_http_headers_helper_grants (layer : LS.config_layer) =
  match T.get "mcp_servers" layer.config with
  | Some (T.Table servers) ->
      List.fold_left
        (fun acc (name, entry) ->
          let* () = acc in
          match T.get "http_headers_helper_env_vars" entry with
          | None | Some (T.Array []) -> Ok ()
          | Some names ->
              let error reason =
                err
                  "mcp_servers.%s.http_headers_helper_env_vars %s in %s"
                  name reason
                  (LS.format_config_layer_source layer.name
                     LS.config_toml_file)
              in
              if not (accepts_helper_grants layer.name) then
                error "requires user or administrator config"
              else if
                (match T.get "url" entry with
                | Some (T.String _) -> false
                | _ -> true)
                || (match T.get "http_headers_helper" entry with
                   | Some (T.String path) ->
                       path = "" || path.[0] <> '/'
                   | _ -> true)
              then
                error
                  "requires a URL and an absolute helper path in the \
                   same entry"
              else
                match names with
                | T.Array items
                  when List.for_all
                         (function
                           | T.String n ->
                               n <> "" && not (String.contains n '=')
                               && not (String.contains n '\000')
                           | _ -> false)
                         items ->
                    Ok ()
                | _ ->
                    error
                      "must be a list of valid environment variable \
                       names")
        (Ok ()) servers
  | _ -> Ok ()

(* ---------- model_provider_requirements.rs ---------- *)

let merge_provider_requirements ~higher ~lower =
  Merge.merge_toml_values lower higher

let validate_required_provider provider =
  match get "base_url" provider with
  | Some (T.String url) when url <> "" -> Ok ()
  | _ -> (
      match get "wire_api" provider with
      | Some (T.String ("responses" | "chat")) -> Ok ()
      | _ -> err "required model provider definition is invalid")

(* ---------- loader legacy backfill / ignore-login ---------- *)

let legacy_managed_backfill legacy =
  (* legacy managed_config backfills allowed sandbox modes including
     read-only, and preserves a user-only approvals reviewer *)
  let modes =
    match get "allowed_sandbox_modes" legacy with
    | Some (T.Array items) ->
        let modes =
          List.filter_map
            (function T.String s -> Some s | _ -> None)
            items
        in
        if List.mem "read-only" modes then modes else "read-only" :: modes
    | _ -> [ "read-only" ]
  in
  T.Table
    (("allowed_sandbox_modes",
      T.Array (List.map (fun m -> T.String m) modes))
    :: List.filter
         (fun (k, _) -> k <> "allowed_sandbox_modes")
         (entries_of legacy))

let ignore_login_requirements requirements =
  T.Table
    (List.filter
       (fun (k, _) ->
         not
           (List.mem k
              [ "allowed_login_methods"; "allowed_chatgpt_workspaces" ]))
       (entries_of requirements))

(* ---------- projectless / discovery ---------- *)

let project_root_markers config =
  match get "project_root_markers" config with
  | Some (T.Array items) ->
      List.filter_map (function T.String s -> Some s | _ -> None) items
  | _ -> [ ".git" ]

let is_projectless ~markers_found ~discovery_skipped =
  (not discovery_skipped) && not markers_found

(* test_support: enterprise requirements are added in order *)
let enterprise_requirements_order layers =
  List.stable_sort
    (fun a b -> compare (LS.precedence a) (LS.precedence b))
    layers

(* bedrock runtime provider overrides *)
let bedrock_provider_valid ~provider_id ~aws_profile =
  List.mem provider_id [ "amazon-bedrock"; "amazon-bedrock-runtime" ]
  || aws_profile = None
