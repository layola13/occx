(* Typed ConfigRequirementsToml surface transcription (completeness
   round, user redirect 2026-12-24: copy complete first).

   Upstream correspondence (52baeae): config/src/config_requirements.rs
   (ConfigRequirementsToml field set + aliases, is_empty, merge_unset_fields,
   into_toml, merge_app_requirements_descending, constrained construction
   defaults for approval/reviewer/sandbox/web-search/windows, otel exact
   projection), application_requirements.rs, application_storage_requirements.rs,
   in_app_browser_requirements.rs, browser_computer_use_requirements.rs,
   workspace_announcements.rs, mcp_requirements.rs (identity/matcher),
   requirements_exec_policy.rs.  Table-based: the raw TOML table is the
   lossless carrier, as in Codex_config_requirements; this module adds the
   typed validation / emptiness / sourced-merge semantics that were only
   shallow there. *)

module T = Codex_toml
module Req = Codex_config_requirements

type source = Req.requirement_source

let entries_of = function T.Table entries -> entries | _ -> []
let get key value = T.get key value

let string_of_value = function T.String s -> Some s | _ -> None
let bool_of_value = function T.Boolean b -> Some b | _ -> None

let string_list_of_value = function
  | T.Array xs ->
      if List.for_all (function T.String _ -> true | _ -> false) xs then
        Some (List.filter_map string_of_value xs)
      else None
  | _ -> None

let blank s = String.trim s = ""

(* Canonical field names; serde aliases: features = feature_requirements,
   network_proxy / experimental_network = network. *)
let canonical_field = function
  | "features" -> "feature_requirements"
  | "network_proxy" | "experimental_network" -> "network"
  | other -> other

let err fmt = Printf.ksprintf (fun s -> Error s) fmt

let ( let* ) = Result.bind

(* Full typed validation lives in Codex_config_requirements since
   round 19 so compose_requirements' per-layer deserialize shares
   it; this alias keeps the typed-surface entry point. *)
let validate_requirements_toml = Req.validate_requirements_toml

let decode_typed ~source raw =
  match validate_requirements_toml raw with
  | Error _ as e -> e
  | Ok () -> Req.decode_requirements ~source raw

(* ---------- is_empty (semantic, not raw-table emptiness) ---------- *)

let value_is_empty key value =
  match (canonical_field key, value) with
  | ("guardian_policy_config" | "guardian_extra_policy"), T.String s ->
      blank s
  | "otel", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match k with
          | "span_attributes" | "resource_attributes" -> entries_of v = []
          | "tracestate" ->
              List.for_all (fun (_, fields) -> entries_of fields = [])
                (entries_of v)
          | "tool_result" -> entries_of v = []
          | _ -> false)
        entries
  | "apps", T.Table apps ->
      List.for_all
        (fun (_, app) ->
          List.for_all
            (fun (k, v) ->
              match k with
              | "tools" ->
                  List.for_all
                    (fun (_, tool) -> entries_of tool = [])
                    (entries_of v)
              | _ -> false)
            (entries_of app))
        apps
  | "application", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match k with
          | "storage" -> entries_of v = []
          | "network" -> false
          | _ -> false)
        entries
  | "models", T.Table entries ->
      List.for_all
        (fun (_, v) -> entries_of v = [])
        entries
  | "feature_requirements", T.Table entries -> entries = []
  | "windows", T.Table entries -> entries = []
  | "browser_use", T.Table entries ->
      (* BrowserUseRequirementsToml::is_empty over the decoded
         struct: unknown fields are ignored at every level
         (no deny_unknown_fields), so only a present known
         field counts; an origin policy is empty iff none of
         its seven known fields is present. *)
      let policy_is_empty v =
        List.for_all
          (fun (k, _) ->
            not
              (List.mem k
                 [
                   "access";
                   "downloads";
                   "uploads";
                   "full_cdp_access";
                   "auto_review";
                   "persistent_approval";
                   "access_approval_lifetime";
                 ]))
          (entries_of v)
      in
      List.for_all
        (fun (k, v) ->
          match k with
          | "default_origin_policy" -> policy_is_empty v
          | "origins" ->
              List.for_all (fun (_, p) -> policy_is_empty p) (entries_of v)
          | "extension" -> get "request_headers" v = None
          | "allow_webmcp" | "bypass_network_sandbox_policy"
          | "allow_history_access" | "disable_auto_review"
          | "allow_global_persistent_approval" ->
              false
          | _ -> true (* unknown subtables are ignored upstream *))
        entries
  | "computer_use", T.Table entries ->
      (* ComputerUseRequirementsToml::is_empty: unknown fields
         ignored at every level; macos/windows count only via
         a non-empty bundle_ids/aumids map or exes list. *)
      List.for_all
        (fun (k, v) ->
          match k with
          | "macos" -> (
              match get "bundle_ids" v with
              | None -> true
              | Some ids -> entries_of ids = [])
          | "windows" ->
              (match get "aumids" v with
               | None -> true
               | Some ids -> entries_of ids = [])
              &&
              (match get "exes" v with
               | None -> true
               | Some (T.Array items) -> items = []
               | Some _ -> false)
          | "allow_locked_computer_use" | "allow_persistent_approval"
          | "default_app_access" ->
              false
          | _ -> true)
        entries
  | "in_app_browser", T.Table entries ->
      (* InAppBrowserRequirementsToml: unknown fields ignored *)
      not (List.mem_assoc "allow_external_browser_settings_import" entries)
  | "marketplaces", T.Table entries ->
      List.for_all
        (fun (k, v) ->
          match (k, v) with
          | "allowed_sources", T.Array items -> items = []
          | _ -> false)
        entries
  | "auto_review", T.Table entries ->
      List.for_all
        (fun (_, v) -> match v with T.Array items -> items = [] | _ -> false)
        entries
  | "hooks", T.Table entries ->
      (* ManagedHooksRequirementsToml::is_empty: no dirs, no handlers *)
      List.for_all
        (fun (k, v) ->
          match k with
          | "managed_dir" | "windows_managed_dir" -> false
          | _ -> ( match v with T.Array items -> items = [] | _ -> false))
        entries
  | "plugins", T.Table entries ->
      List.for_all (fun (_, v) -> entries_of v = []) entries
  | "model_providers", T.Table entries -> entries = []
  | "workload_grants", T.Array _ -> false
  | _, T.Table entries -> entries = []
  | _ -> false

let requirements_toml_is_empty raw =
  List.for_all (fun (k, v) -> value_is_empty k v) (entries_of raw)

(* ---------- sourced merge (merge_unset_fields / into_toml) ---------- *)

type sourced_fields = (string * T.value * source) list

let field_of sourced name =
  List.find_map
    (fun (k, v, s) -> if k = name then Some (v, s) else None)
    sourced

let merge_apps_descending base incoming =
  let merge_app base_app incoming_app =
    let enabled =
      match (get "enabled" base_app, get "enabled" incoming_app) with
      | Some (T.Boolean false), _ | _, Some (T.Boolean false) ->
          Some (T.Boolean false)
      | Some v, _ -> Some v
      | None, v -> v
    in
    let tools =
      let base_tools = entries_of (Option.value (get "tools" base_app) ~default:(T.Table [])) in
      let incoming_tools =
        entries_of (Option.value (get "tools" incoming_app) ~default:(T.Table []))
      in
      let merged =
        List.fold_left
          (fun acc (tool_name, incoming_tool) ->
            let base_tool =
              Option.value (List.assoc_opt tool_name acc) ~default:(T.Table [])
            in
            let fill key =
              match (get key base_tool, get key incoming_tool) with
              | Some v, _ -> Some v
              | None, v -> v
            in
            let fields =
              List.filter_map
                (fun key ->
                  Option.map (fun v -> (key, v)) (fill key))
                [ "approval_mode"; "analytics_result_source" ]
            in
            (tool_name, T.Table fields)
            :: List.filter (fun (k, _) -> k <> tool_name) acc)
          base_tools incoming_tools
      in
      if merged = [] then None
      else
        (* AppToolsRequirementsToml.tools is a BTreeMap: sorted by name *)
        Some
          (T.Table
             (List.sort (fun (a, _) (b, _) -> String.compare a b) merged))
    in
    T.Table
      (List.filter_map
         (fun (k, v) -> Option.map (fun v -> (k, v)) v)
         [ ("enabled", enabled); ("tools", tools) ])
  in
  let base_apps = entries_of base in
  List.fold_left
    (fun acc (app_id, incoming_app) ->
      let base_app =
        Option.value (List.assoc_opt app_id acc) ~default:(T.Table [])
      in
      (app_id, merge_app base_app incoming_app)
      :: List.filter (fun (k, _) -> k <> app_id) acc)
    base_apps (entries_of incoming)
  (* AppsRequirementsToml.apps is a BTreeMap: sorted by app id *)
  |> fun apps ->
  T.Table (List.sort (fun (a, _) (b, _) -> String.compare a b) apps)

(* merge_unset_fields: fill missing fields from [other] with [source];
   blank guardian policies are dropped; auto_review unions required
   models and fills ignore_rules (composite source on contribution);
   apps merge descending; permissions.network is split out. *)
(* ApplicationRequirementsToml deserialize normalization:
   network.enabled defaults true, domain keys lowercase with a
   single trailing dot stripped (EXAMPLE.com. = example.com). *)
let normalize_application_value value =
  match get "network" value with
  | None -> value
  | Some network ->
      let domains =
        match get "domains" network with
        | Some domains ->
            Some
              (T.Table
                 (List.map
                    (fun (domain, permission) ->
                      let d = String.lowercase_ascii domain in
                      let d =
                        if d <> "" && d.[String.length d - 1] = '.' then
                          String.sub d 0 (String.length d - 1)
                        else d
                      in
                      (d, permission))
                    (entries_of domains)))
        | None -> None
      in
      let network_entries =
        List.filter
          (fun (k, _) -> k <> "enabled" && k <> "domains")
          (entries_of network)
      in
      let enabled =
        match get "enabled" network with
        | Some _ as v -> v
        | None -> Some (T.Boolean true)
      in
      let network =
        T.Table
          (network_entries
          @ (match enabled with Some v -> [ ("enabled", v) ] | None -> [])
          @ match domains with Some v -> [ ("domains", v) ] | None -> [])
      in
      T.Table
        (("network", network)
        :: List.filter (fun (k, _) -> k <> "network") (entries_of value))

let merge_unset_fields sourced ~source other =
  let other_entries =
    List.filter_map
      (fun (k, v) ->
        let k = canonical_field k in
        match (k, v) with
        | ("guardian_policy_config" | "guardian_extra_policy"), T.String s
          when blank s ->
            None
        | ("gateway" | "remote_sandbox_config"), _ -> None
        | "application", _ -> Some (k, normalize_application_value v)
        | "browser_use", T.Table entries ->
            (* typed decode drops unknown browser_use subtables and
               unknown extension keys *)
            Some
              ( k,
                T.Table
                  (List.filter_map
                     (fun (bk, bv) ->
                       match bk with
                       | "extension" ->
                           Some
                             ( bk,
                               T.Table
                                 (List.filter
                                    (fun (ek, _) -> ek = "request_headers")
                                    (entries_of bv)) )
                       | "allow_webmcp" | "bypass_network_sandbox_policy"
                       | "allow_history_access" | "disable_auto_review"
                       | "allow_global_persistent_approval"
                       | "default_origin_policy" | "origins" ->
                           Some (bk, bv)
                       | _ -> None)
                     entries) )
        | _ -> Some (k, v))
      (entries_of other)
  in
  (* split permissions.network into permissions_network *)
  let other_entries, permissions_network =
    match List.assoc_opt "permissions" other_entries with
    | Some permissions -> (
        match get "network" permissions with
        | Some network ->
            let permissions =
              T.Table
                (List.filter
                   (fun (k, _) -> k <> "network")
                   (entries_of permissions))
            in
            ( ("permissions", permissions)
              :: List.filter (fun (k, _) -> k <> "permissions") other_entries,
              Some network )
        | None -> (other_entries, None))
    | None -> (other_entries, None)
  in
  let sourced =
    match permissions_network with
    | Some network when field_of sourced "permissions_network" = None ->
        sourced @ [ ("permissions_network", network, source) ]
    | _ -> sourced
  in
  List.fold_left
    (fun sourced (key, value) ->
      match (key, field_of sourced key) with
      | "auto_review", Some (existing, existing_source) ->
          let required =
            let existing_models =
              Option.value
                (Option.bind (get "required_on_models" existing)
                   string_list_of_value)
                ~default:[]
            in
            let incoming_models =
              Option.value
                (Option.bind (get "required_on_models" value)
                   string_list_of_value)
                ~default:[]
            in
            existing_models
            @ List.filter
                (fun m -> not (List.mem m existing_models))
                incoming_models
          in
          let ignore_rules =
            match get "ignore_rules" existing with
            | Some _ as v -> v
            | None -> get "ignore_rules" value
          in
          let contributed =
            required
            <> Option.value
                 (Option.bind (get "required_on_models" existing)
                    string_list_of_value)
                 ~default:[]
            || (get "ignore_rules" existing = None && ignore_rules <> None)
          in
          let merged =
            T.Table
              (List.filter_map
                 (fun (k, v) -> Option.map (fun v -> (k, v)) v)
                 [
                   ( "required_on_models",
                     if required = [] then get "required_on_models" existing
                     else
                       Some
                         (T.Array (List.map (fun m -> T.String m) required))
                   );
                   ("ignore_rules", ignore_rules);
                 ])
          in
          let merged_source =
            if contributed && existing_source <> source then
              Req.composite_source [ existing_source; source ]
            else existing_source
          in
          List.map
            (fun (k, v, s) ->
              if k = key then (k, merged, merged_source) else (k, v, s))
            sourced
      | "apps", Some (existing, existing_source) ->
          List.map
            (fun (k, v, s) ->
              if k = key then
                (k, merge_apps_descending existing value, existing_source)
              else (k, v, s))
            sourced
      | _, Some _ -> sourced
      | _, None -> sourced @ [ (key, value, source) ])
    sourced other_entries

let into_toml sourced =
  let permissions =
    match
      (field_of sourced "permissions", field_of sourced "permissions_network")
    with
    | Some (permissions, _), Some (network, _) ->
        Some
          (T.Table
             (("network", network)
             :: List.filter
                  (fun (k, _) -> k <> "network")
                  (entries_of permissions)))
    | Some (permissions, _), None -> Some permissions
    | None, Some (network, _) -> Some (T.Table [ ("network", network) ])
    | None, None -> None
  in
  let network =
    match field_of sourced "network" with
    | Some (network, _) -> Some network
    | None ->
        Option.bind permissions (fun p -> get "network" p)
  in
  let fields =
    List.filter_map
      (fun (k, v, _) ->
        match k with
        | "permissions" | "permissions_network" | "network" -> None
        | _ -> Some (k, v))
      sourced
  in
  let fields =
    match permissions with
    | Some p -> fields @ [ ("permissions", p) ]
    | None -> fields
  in
  let fields =
    match network with
    | Some n -> fields @ [ ("network", n) ]
    | None -> fields
  in
  T.Table fields

(* ---------- constrained construction defaults ---------- *)

(* ManagedHooksRequirementsToml (hook_config.rs) + the managed_hooks
   ConstrainedWithSource construction in ConfigRequirements::try_from:
   present only when handler_count > 0, and set() rejects any drift
   from the sourced value with InvalidValue field_name "hooks". *)
type managed_hooks_requirements = {
  managed_dir : string option;
  windows_managed_dir : string option;
  hook_events : T.value;
}

let managed_hooks_handler_count events =
  List.fold_left
    (fun acc (_, groups) ->
      match groups with
      | T.Array groups ->
          acc
          + List.fold_left
              (fun acc group ->
                match get "hooks" group with
                | Some (T.Array handlers) -> acc + List.length handlers
                | _ -> acc)
              0 groups
      | _ -> acc)
    0 (entries_of events)

(* Round 39: hooks is Box<HookEventsToml> upstream, so the derived
   Debug renders the HookEventsToml struct, not TOML text.  The raw
   table was validated before this is reached; an undecodable table
   falls back to the default (all-empty) events. *)
let managed_hooks_debug m =
  let hooks =
    match
      Codex_config_hook_handler_config.decode_events_toml m.hook_events
    with
    | Ok events -> events
    | Error _ -> []
  in
  Codex_config_hook_handler_config.managed_hooks_debug
    {
      Codex_config_hook_handler_config.managed_dir = m.managed_dir;
      windows_managed_dir = m.windows_managed_dir;
      hooks;
    }

let managed_hooks_of_raw ~source raw =
  match get "hooks" raw with
  | Some (T.Table entries) ->
      let events =
        T.Table
          (List.filter
             (fun (k, _) ->
               k <> "managed_dir" && k <> "windows_managed_dir")
             entries)
      in
      let value =
        {
          managed_dir =
            Option.bind (get "managed_dir" (T.Table entries)) string_of_value;
          windows_managed_dir =
            Option.bind
              (get "windows_managed_dir" (T.Table entries))
              string_of_value;
          hook_events = events;
        }
      in
      if managed_hooks_handler_count events = 0 then None
      else
        let allowed = managed_hooks_debug value in
        (match
           Req.constrained_new value (fun candidate ->
               if candidate = value then Ok ()
               else
                 Error
                   (Req.Invalid_value
                      {
                        field_name = "hooks";
                        candidate = managed_hooks_debug candidate;
                        allowed;
                        requirement_source = source;
                      }))
         with
        | Ok constrained ->
            Some { Req.constrained; source = Some source }
        | Error _ -> None)
  | _ -> None

type constrained_view = {
  approval_default : string;
  approval_allowed : string list option;
  reviewer_default : string;
  reviewer_allowed : string list option;
  sandbox_allowed : string list option;
  web_search_default : string;
  web_search_allowed : string list;
  windows_default : string option;
  windows_allowed : string list option;
  windows_allow_mxc : bool;
  enforce_residency : string option;
}

let approval_debug = function
  | "untrusted" -> "UnlessTrusted"
  | "on-failure" -> "OnFailure"
  | "on-request" -> "OnRequest"
  | "never" -> "Never"
  | "granular" -> "Granular"
  | other -> other

let reviewer_canonical = function
  | "guardian_subagent" -> "auto_review"
  | other -> other

let sandbox_debug = function
  | "read-only" -> "ReadOnly"
  | "workspace-write" -> "WorkspaceWrite"
  | "danger-full-access" -> "DangerFullAccess"
  | "external-sandbox" -> "ExternalSandbox"
  | other -> other

let web_search_debug = function
  | "disabled" -> "Disabled"
  | "cached" -> "Cached"
  | "indexed" -> "Indexed"
  | "live" -> "Live"
  | other -> other

(* try_into: empty allow-lists for reviewers/windows are EmptyField;
   approval/reviewer default = first allowed; web-search always allows
   Disabled and defaults to the single/first configured mode (Disabled
   when empty); windows prefers elevated fallback, MXC allowed unless
   allow_mxc = false (require_mxc forces MXC-only view). *)
let constrained_view_of raw =
  let allowed key =
    Option.bind (get key raw) string_list_of_value
  in
  let* () =
    match allowed "allowed_approvals_reviewers" with
    | Some [] ->
        Error
          (Req.constraint_error_to_string
             (Req.Empty_field
                { field_name = "allowed_approvals_reviewers" }))
    | _ -> Ok ()
  in
  let windows = get "windows" raw in
  let windows_allowed =
    Option.bind windows (fun w ->
        Option.bind (get "allowed_sandbox_implementations" w)
          string_list_of_value)
  in
  let* () =
    match windows_allowed with
    | Some [] ->
        Error
          (Req.constraint_error_to_string
             (Req.Empty_field
                { field_name = "windows.allowed_sandbox_implementations" }))
    | _ -> Ok ()
  in
  let approval_allowed = allowed "allowed_approval_policies" in
  let reviewer_allowed =
    Option.map (List.map reviewer_canonical)
      (allowed "allowed_approvals_reviewers")
  in
  let web_search_configured =
    Option.value (allowed "allowed_web_search_modes") ~default:[]
  in
  let web_search_allowed =
    if List.mem "disabled" web_search_configured then web_search_configured
    else "disabled" :: web_search_configured
  in
  let windows_allow_mxc =
    match Option.bind windows (fun w -> get "allow_mxc" w) with
    | Some (T.Boolean b) -> b
    | _ -> true
  in
  let windows_require_mxc =
    match Option.bind windows (fun w -> get "require_mxc" w) with
    | Some (T.Boolean b) -> b
    | _ -> false
  in
  Ok
    {
      approval_default =
        (match approval_allowed with
        | Some (first :: _) -> first
        | _ -> "on-request");
      approval_allowed;
      reviewer_default =
        (match reviewer_allowed with
        | Some (first :: _) -> first
        | _ -> "user");
      reviewer_allowed;
      sandbox_allowed = allowed "allowed_sandbox_modes";
      web_search_default =
        (match web_search_configured with
        | first :: _ -> first
        | [] -> "disabled");
      web_search_allowed;
      windows_default =
        (if windows_require_mxc then Some "mxc"
         else
           match windows_allowed with
           | Some implementations ->
               if List.mem "elevated" implementations then Some "elevated"
               else List.nth_opt implementations 0
           | None -> None);
      windows_allowed;
      windows_allow_mxc;
      enforce_residency =
        Option.bind (get "enforce_residency" raw) string_of_value;
    }

let can_set_windows view candidate =
  match (view.windows_allowed, candidate) with
  | None, _ -> true
  | Some _, None -> false
  | Some _, Some "mxc" -> view.windows_allow_mxc
  | Some allowed, Some mode -> List.mem mode allowed

(* ---------- otel exact projection ---------- *)

let otel_exact_fields =
  [
    "tool_result";
    "headers_helper";
    "headers_helper_refresh_interval_ms";
    "log_user_prompt";
    "log_sse_deltas";
    "log_agent_responses";
    "log_guardian_assessments";
    "environment";
    "exporter";
    "trace_exporter";
    "metrics_exporter";
  ]

let otel_map_fields =
  [ "span_attributes"; "resource_attributes"; "tracestate" ]

(* apply_exact_to_config for [otel]: scalar/exporter fields replace,
   attribute/tracestate maps merge per managed key only. *)
let apply_otel_exact requirements config =
  match get "otel" requirements with
  | None -> config
  | Some otel ->
      if value_is_empty "otel" otel then config
      else
        let existing =
          entries_of (Option.value (get "otel" config) ~default:(T.Table []))
        in
        let merged =
          List.fold_left
            (fun acc (key, value) ->
              if List.mem key otel_exact_fields then
                (key, value) :: List.filter (fun (k, _) -> k <> key) acc
              else if List.mem key otel_map_fields then
                let existing_map =
                  entries_of
                    (Option.value (List.assoc_opt key acc)
                       ~default:(T.Table []))
                in
                let merged_map =
                  if key = "tracestate" then
                    List.fold_left
                      (fun acc (member, fields) ->
                        if entries_of fields = [] then acc
                        else
                          let existing_fields =
                            entries_of
                              (Option.value (List.assoc_opt member acc)
                                 ~default:(T.Table []))
                          in
                          let merged_fields =
                            List.fold_left
                              (fun acc (k, v) ->
                                (k, v)
                                :: List.filter (fun (ek, _) -> ek <> k) acc)
                              existing_fields (entries_of fields)
                          in
                          (member, T.Table merged_fields)
                          :: List.filter (fun (k, _) -> k <> member) acc)
                      existing_map (entries_of value)
                  else
                    List.fold_left
                      (fun acc (k, v) ->
                        (k, v) :: List.filter (fun (ek, _) -> ek <> k) acc)
                      existing_map (entries_of value)
                in
                (key, T.Table merged_map)
                :: List.filter (fun (k, _) -> k <> key) acc
              else acc)
            existing (entries_of otel)
        in
        T.Table
          (("otel", T.Table merged)
          :: List.filter (fun (k, _) -> k <> "otel") (entries_of config))

let otel_exact_requirement_for_path requirements segments =
  match get "otel" requirements with
  | None -> None
  | Some otel -> (
      match segments with
      | "otel" :: rest ->
          let managed key =
            match get key otel with
            | Some v -> not (value_is_empty "otel" (T.Table [ (key, v) ]))
            | None -> false
          in
          (match rest with
          | [] ->
              List.find_map
                (fun key ->
                  if managed key then Some ("otel." ^ key) else None)
                (otel_exact_fields @ otel_map_fields)
          | key :: sub ->
              if List.mem key otel_exact_fields && managed key then
                Some ("otel." ^ key)
              else if List.mem key otel_map_fields then
                match (get key otel, sub) with
                | Some _map, [] ->
                    if managed key then Some ("otel." ^ key) else None
                | Some map, [ entry ] ->
                    if key = "tracestate" then
                      match get entry map with
                      | Some fields when entries_of fields <> [] ->
                          Some "otel.tracestate"
                      | _ -> None
                    else if List.mem_assoc entry (entries_of map) then
                      Some ("otel." ^ key)
                    else None
                | Some map, entry :: _ when key = "tracestate" -> (
                    match get entry map with
                    | Some fields ->
                        if
                          List.mem_assoc (List.hd sub) (entries_of fields)
                          || entries_of fields <> []
                             && List.length sub >= 1
                             && List.mem_assoc (List.nth sub 0)
                                  (entries_of fields)
                        then Some "otel.tracestate"
                        else None
                    | None -> None)
                | _ -> None
              else None)
      | _ -> None)

(* ---------- MCP server requirements identity/matcher ---------- *)

type mcp_value_matcher =
  | Exact of string
  | Prefix of string
  | Regex of string

(* protocol/src/mcp_policy.rs McpServerRequirement: Identity keeps
   the released exact-match contract (identity.command / identity.url
   strings); Command/Url are the matcher forms under the same key
   (identity.command = { executable, args = [{match, value|
   expression}] }, identity.url = { match, value|expression }).
   Sibling fields beside [identity] are ignored; a requirement
   without [identity] is the missing-field error. *)
type mcp_identity =
  | Legacy_command of string
  | Legacy_url of string
  | Matcher_command of {
      executable : string;
      args : mcp_value_matcher list;
    }
  | Matcher_url of mcp_value_matcher

(* Matcher semantics delegate to Codex_config_mcp, which carries
   the regex_lite engine and mcp_requirements.rs wording verbatim
   (compile_full_regex wraps \\A(?:expression)\\z; validate
   reports "invalid regex `..`: <regex_lite Display>" or the
   cannot-be-used-for-full-value-matching wrap failure).  The
   typed-surface matcher type stays as the decode carrier. *)
module Mcp = Codex_config_mcp

let mcp_matcher = function
  | Exact value -> Mcp.Exact { value }
  | Prefix value -> Mcp.Prefix { value }
  | Regex expression -> Mcp.Regex { expression }

let matcher_matches matcher value =
  Mcp.matches_value (mcp_matcher matcher) value

(* Serde untagged RawMcpServerIdentity: every inner failure (bad
   matcher tag/payload, unknown fields, missing executable/args,
   sibling keys beside a matcher table, ill-typed command/url) is
   buffered and discarded; a table matching no variant reports
   only this bare message.  A regex expression is a plain string
   at deserialize time: compilability is loader-side validation
   (validate_mcp_requirements below), never a decode error. *)
let no_identity_variant =
  "data did not match any variant of untagged enum RawMcpServerIdentity"

(* McpServerValueMatcher: serde tag [match], deny_unknown_fields. *)
let decode_value_matcher value =
  match value with
  | T.Table entries -> (
      match List.assoc_opt "match" entries with
      | Some (T.String "exact") -> (
          match entries with
          | [ ("match", _); ("value", T.String v) ]
          | [ ("value", T.String v); ("match", _) ] ->
              Ok (Exact v)
          | _ -> Error no_identity_variant)
      | Some (T.String "prefix") -> (
          match entries with
          | [ ("match", _); ("value", T.String v) ]
          | [ ("value", T.String v); ("match", _) ] ->
              Ok (Prefix v)
          | _ -> Error no_identity_variant)
      | Some (T.String "regex") -> (
          match entries with
          | [ ("match", _); ("expression", T.String pattern) ]
          | [ ("expression", T.String pattern); ("match", _) ] ->
              Ok (Regex pattern)
          | _ -> Error no_identity_variant)
      | _ -> Error no_identity_variant)
  | _ -> Error no_identity_variant

let decode_mcp_identity _server_name value =
  match value with
  | T.Table _ -> (
      match get "identity" value with
      | None -> err "missing field `identity`"
      | Some identity -> (
          let keys = List.map fst (entries_of identity) in
          (* RawMcpServerIdentity is untagged, tried in declaration
             order: Exact(McpServerIdentity) first -- itself untagged
             Command{command: String} then Url{url: String}, neither
             deny_unknown_fields, so a string command/url wins over
             every sibling (unknown keys, the other key in any shape,
             even a well-formed matcher table) and command wins over
             url -- then the deny-unknown command matcher, then the
             deny-unknown url value matcher.  A matcher table with any
             sibling key therefore matches no variant. *)
          match (get "command" identity, get "url" identity) with
          | Some (T.String command), _ -> Ok (Legacy_command command)
          | _, Some (T.String url) -> Ok (Legacy_url url)
          | Some (T.Table _ as matcher), None when keys = [ "command" ] -> (
              match
                ( List.sort String.compare (List.map fst (entries_of matcher)),
                  get "executable" matcher,
                  get "args" matcher )
              with
              | [ "args"; "executable" ], Some (T.String executable),
                Some (T.Array items) ->
                  let rec go acc = function
                    | [] -> Ok (List.rev acc)
                    | item :: rest -> (
                        match decode_value_matcher item with
                        | Ok m -> go (m :: acc) rest
                        | Error _ as e -> e)
                  in
                  let* args = go [] items in
                  Ok (Matcher_command { executable; args })
              | _ -> Error no_identity_variant)
          | None, Some (T.Table _ as matcher) when keys = [ "url" ] ->
              let* m = decode_value_matcher matcher in
              Ok (Matcher_url m)
          | _ -> Error no_identity_variant))
  | other ->
      err "invalid type: %s, expected struct RawMcpServerRequirement"
        (T.unexpected other)

let mcp_identity_matches identity ~command ~args ~url =
  match identity with
  | Legacy_command expected -> command = Some expected
  | Legacy_url expected -> url = Some expected
  | Matcher_url matcher ->
      Option.fold ~none:false ~some:(matcher_matches matcher) url
  | Matcher_command { executable; args = matchers } ->
      command = Some executable
      && List.length matchers = List.length args
      && List.for_all2 matcher_matches matchers args

(* Loader-side regex validation (config_requirements.rs
   validate_mcp_server_requirements, called from TryFrom after
   deserialize): identity forms need no validation; command args
   validate in index order with the index wrapper; url matchers
   validate bare.  mcp_servers and plugins are BTreeMaps upstream,
   so iteration is sorted by server / plugin name (byte order),
   top-level servers before plugins however the document orders
   them.  Failures report server (or plugin/server) name + source
   via ConstraintError::McpServerRequirementParse. *)
let validate_mcp_identity_regex = function
  | Legacy_command _ | Legacy_url _ -> Ok ()
  | Matcher_url matcher -> Mcp.validate_value_matcher (mcp_matcher matcher)
  | Matcher_command { args; _ } ->
      let rec go index = function
        | [] -> Ok ()
        | matcher :: rest -> (
            match Mcp.validate_value_matcher (mcp_matcher matcher) with
            | Ok () -> go (index + 1) rest
            | Error reason ->
                err "invalid argument matcher at index %d: %s" index reason)
      in
      go 0 args

(* Two phases, as upstream (round 32): deserialize first, in
   document order -- mcp_servers / plugins are BTreeMaps, a plugin
   is struct PluginMcpRequirements, a requirement without
   [identity] is missing-field, a no-variant identity is the bare
   untagged message; none of these is wrapped in the
   ConstraintError, because upstream fails before TryFrom.  Only
   then does loader-side regex validation run over the
   deserialized maps, sorted by server / plugin name (byte order),
   top-level servers before plugins however the document orders
   them, reporting server (or plugin/server) name + source via
   ConstraintError::McpServerRequirementParse.  Unknown top-level
   and plugin keys are ignored (no deny_unknown_fields). *)
let validate_mcp_requirements ~source raw =
  let decode_servers = function
    | T.Table entries ->
        List.fold_left
          (fun acc (name, requirement) ->
            let* decoded = acc in
            let* identity = decode_mcp_identity name requirement in
            Ok ((name, identity) :: decoded))
          (Ok []) entries
        |> Result.map List.rev
    | other -> err "invalid type: %s, expected a map" (T.unexpected other)
  in
  let decode_plugins = function
    | T.Table plugins ->
        List.fold_left
          (fun acc (plugin_id, plugin) ->
            let* decoded = acc in
            match plugin with
            | T.Table _ -> (
                match get "mcp_servers" plugin with
                | None -> Ok ((plugin_id, []) :: decoded)
                | Some servers ->
                    let* servers = decode_servers servers in
                    Ok ((plugin_id, servers) :: decoded))
            | other ->
                err "invalid type: %s, expected struct PluginMcpRequirements"
                  (T.unexpected other))
          (Ok []) plugins
        |> Result.map List.rev
    | other -> err "invalid type: %s, expected a map" (T.unexpected other)
  in
  let* top, plugins =
    match raw with
    | T.Table entries ->
        List.fold_left
          (fun acc (key, value) ->
            let* top, plugins = acc in
            match key with
            | "mcp_servers" ->
                let* servers = decode_servers value in
                Ok (servers, plugins)
            | "plugins" ->
                let* decoded = decode_plugins value in
                Ok (top, decoded)
            | _ -> Ok (top, plugins))
          (Ok ([], [])) entries
    | other ->
        err "invalid type: %s, expected struct ConfigRequirementsToml"
          (T.unexpected other)
  in
  let check_sorted prefix servers =
    List.fold_left
      (fun acc (name, identity) ->
        let* () = acc in
        match validate_mcp_identity_regex identity with
        | Ok () -> Ok ()
        | Error reason ->
            Error
              (Req.constraint_error_to_string
                 (Req.Mcp_server_requirement_parse
                    {
                      server_name = prefix ^ name;
                      requirement_source = source;
                      reason;
                    })))
      (Ok ())
      (List.sort (fun (a, _) (b, _) -> String.compare a b) servers)
  in
  let* () = check_sorted "" top in
  List.fold_left
    (fun acc (plugin_id, servers) ->
      let* () = acc in
      check_sorted (plugin_id ^ "/") servers)
    (Ok ())
    (List.sort (fun (a, _) (b, _) -> String.compare a b) plugins)

(* ---------- exec policy requirements ---------- *)

type exec_prefix_rule = {
  pattern : string list;
  decision : string;
  justification : string option;
  (* requirements_exec_policy.rs PrefixPattern.canonical_matching:
     caseless token comparison.  Retained through conversion --
     dropping it silently un-matches a forbidden rule written in
     another case (round 16). *)
  canonical_matching : bool;
}

(* RequirementsExecPolicyToml raw parse (requirements_exec_policy.rs):
   pattern tokens keep token/any_of alternatives unexpanded,
   canonical_matching defaults false, decision is the kebab-case
   enum (allow/prompt/prompt-user/forbidden) or absent.  The
   upstream structs carry no deny_unknown_fields, so unknown
   fields are ignored; known fields are serde-struct fields, so
   a duplicate is duplicate-field and an ill-typed value errors
   instead of dropping to None/default (round 16). *)
type exec_policy_pattern_token = {
  token : string option;
  any_of : string list option;
}

type exec_policy_prefix_rule_toml = {
  canonical_matching : bool;
  toml_pattern : exec_policy_pattern_token list;
  toml_decision : string option;
  toml_justification : string option;
}

let exec_policy_decision_variants =
  [ "allow"; "prompt"; "prompt-user"; "forbidden" ]

(* First duplicated known field in document order, if any. *)
let duplicate_known_field known entries =
  let rec go seen = function
    | [] -> None
    | (k, _) :: rest ->
        if List.mem k known && List.mem k seen then Some k
        else go (if List.mem k known then k :: seen else seen) rest
  in
  go [] entries

let decode_exec_pattern_token token =
  match token with
  | T.Table entries -> (
      match duplicate_known_field [ "token"; "any_of" ] entries with
      | Some k -> Error (Printf.sprintf "duplicate field `%s`" k)
      | None -> (
          let token_value =
            match get "token" token with
            | None -> Ok None
            | Some (T.String s) -> Ok (Some s)
            | Some v ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a string for `token`"
                     (T.unexpected v))
          in
          let any_of_value =
            match get "any_of" token with
            | None -> Ok None
            | Some (T.Array options) ->
                if
                  List.for_all
                    (function T.String _ -> true | _ -> false)
                    options
                then
                  Ok
                    (Some
                       (List.filter_map string_of_value options))
                else
                  Error
                    (Printf.sprintf
                       "invalid type: %s, expected a string for \
                        `any_of`"
                       (T.unexpected
                          (List.find
                             (function T.String _ -> false | _ -> true)
                             options)))
            | Some v ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a list for `any_of`"
                     (T.unexpected v))
          in
          match (token_value, any_of_value) with
          | Ok token, Ok any_of -> Ok { token; any_of }
          | Error e, _ | _, Error e -> Error e))
  | v ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected struct \
            RequirementsExecPolicyPatternTokenToml"
           (T.unexpected v))

let decode_exec_prefix_rule_toml item =
  match item with
  | T.Table entries -> (
      match
        duplicate_known_field
          [ "canonical_matching"; "pattern"; "decision"; "justification" ]
          entries
      with
      | Some k -> Error (Printf.sprintf "duplicate field `%s`" k)
      | None -> (
          let canonical =
            match get "canonical_matching" item with
            | None -> Ok false
            | Some (T.Boolean b) -> Ok b
            | Some v ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a boolean for \
                      `canonical_matching`"
                     (T.unexpected v))
          in
          let pattern =
            match get "pattern" item with
            | None -> Error "missing field `pattern`"
            | Some (T.Array tokens) ->
                let rec go acc = function
                  | [] -> Ok (List.rev acc)
                  | token :: rest -> (
                      match decode_exec_pattern_token token with
                      | Ok token -> go (token :: acc) rest
                      | Error e -> Error e)
                in
                go [] tokens
            | Some v ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a list for `pattern`"
                     (T.unexpected v))
          in
          let decision =
            match get "decision" item with
            | None -> Ok None
            | Some (T.String decision)
              when List.mem decision exec_policy_decision_variants ->
                Ok (Some decision)
            | Some (T.String other) ->
                Error
                  (Printf.sprintf
                     "unknown variant `%s`, expected one of `allow`, \
                      `prompt`, `prompt-user`, `forbidden`"
                     other)
            | Some v ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a string for `decision`"
                     (T.unexpected v))
          in
          let justification =
            match get "justification" item with
            | None -> Ok None
            | Some (T.String s) -> Ok (Some s)
            | Some v ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a string for \
                      `justification`"
                     (T.unexpected v))
          in
          match (canonical, pattern, decision, justification) with
          | Ok canonical_matching, Ok toml_pattern, Ok toml_decision,
            Ok toml_justification ->
              Ok
                {
                  canonical_matching;
                  toml_pattern;
                  toml_decision;
                  toml_justification;
                }
          | Error e, _, _, _
          | _, Error e, _, _
          | _, _, Error e, _
          | _, _, _, Error e ->
              Error e))
  | v ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected struct \
            RequirementsExecPolicyPrefixRuleToml"
           (T.unexpected v))

let decode_exec_policy_toml raw =
  let rules =
    match get "rules" raw with Some rules -> rules | None -> raw
  in
  match get "prefix_rules" rules with
  | Some (T.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match decode_exec_prefix_rule_toml item with
            | Ok rule -> go (rule :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | _ -> Error "missing field `prefix_rules`"

(* to_policy (requirements_exec_policy.rs): per rule, in order --
   blank justification, empty pattern, invalid pattern token
   (blank token / empty or blank any_of / both / neither), then
   allow/missing decision.  Head any_of expands into one program
   rule per alternative upstream; tail alternatives stay Alts
   there and expand cartesian here, which is decision-equivalent
   for prefix matching. *)
let exec_policy_to_rules ~fail toml_rules =
  if toml_rules = [] then fail "rules prefix_rules cannot be empty"
  else
    let rec go index acc = function
      | [] -> Ok (List.rev acc)
      | rule :: rest -> (
          match rule.toml_justification with
          | Some justification when blank justification ->
              fail
                (Printf.sprintf
                   "rules prefix_rule at index %d has an empty \
                    justification"
                   index)
          | _ ->
              if rule.toml_pattern = [] then
                fail
                  (Printf.sprintf
                     "rules prefix_rule at index %d has an empty pattern"
                     index)
              else
                let invalid_token =
                  let rec scan token_index = function
                    | [] -> None
                    | token :: tokens -> (
                        let reason =
                          match (token.token, token.any_of) with
                          | Some single, None ->
                              if blank single then
                                Some "token cannot be empty"
                              else None
                          | None, Some [] -> Some "any_of cannot be empty"
                          | None, Some alternatives ->
                              if List.exists blank alternatives then
                                Some "any_of cannot include empty tokens"
                              else None
                          | Some _, Some _ ->
                              Some "set either token or any_of, not both"
                          | None, None -> Some "set either token or any_of"
                        in
                        match reason with
                        | Some reason -> Some (token_index, reason)
                        | None -> scan (token_index + 1) tokens)
                  in
                  scan 0 rule.toml_pattern
                in
                match invalid_token with
                | Some (token_index, reason) ->
                    fail
                      (Printf.sprintf
                         "rules prefix_rule at index %d has an invalid \
                          pattern token at index %d: %s"
                         index token_index reason)
                | None -> (
                    match rule.toml_decision with
                    | Some "allow" ->
                        fail
                          (Printf.sprintf
                             "rules prefix_rule at index %d has decision \
                              'allow', which is not permitted in \
                              requirements.toml: Codex merges these \
                              rules with other config and uses the most \
                              restrictive result (use 'prompt', \
                              'prompt-user', or 'forbidden')"
                             index)
                    | None ->
                        fail
                          (Printf.sprintf
                             "rules prefix_rule at index %d is missing a \
                              decision"
                             index)
                    | Some decision ->
                        let alternatives =
                          List.map
                            (fun token ->
                              match (token.token, token.any_of) with
                              | Some single, _ -> [ single ]
                              | None, Some alternatives -> alternatives
                              | None, None -> [])
                            rule.toml_pattern
                        in
                        let patterns =
                          List.fold_left
                            (fun acc options ->
                              List.concat_map
                                (fun prefix ->
                                  List.map
                                    (fun option -> prefix @ [ option ])
                                    options)
                                acc)
                            [ [] ] alternatives
                        in
                        let rules =
                          List.map
                            (fun pattern ->
                              {
                                pattern;
                                decision;
                                justification = rule.toml_justification;
                                canonical_matching =
                                  rule.canonical_matching;
                              })
                            patterns
                        in
                        go (index + 1) (List.rev_append rules acc) rest))
    in
    go 0 [] toml_rules

let decode_exec_policy ~source raw =
  let fail reason =
    Error
      (Req.constraint_error_to_string
         (Req.Exec_policy_parse { requirement_source = source; reason }))
  in
  match get "rules" raw with
  | None -> Ok []
  | Some rules -> (
      match get "prefix_rules" rules with
      | None -> Ok []
      | Some (T.Array _) -> (
          match decode_exec_policy_toml raw with
          | Ok toml_rules -> exec_policy_to_rules ~fail toml_rules
          | Error reason -> fail reason)
      | Some v ->
          fail
            (Printf.sprintf
               "invalid type: %s, expected a list for `rules.prefix_rules`"
               (T.unexpected v)))

(* Network domain permission containers project to allowed/denied lists. *)
let network_domain_projection domains =
  let allowed, denied =
    List.partition (fun (_, v) -> v = T.String "allow") (entries_of domains)
  in
  ( List.map fst allowed,
    List.map fst denied )

let header_injection_debug injection =
  (* names only; values redacted *)
  let names =
    List.map fst (entries_of (Option.value (get "headers" injection) ~default:(T.Table [])))
  in
  Printf.sprintf "NetworkHeaderInjection { host: %s, headers: [%s] }"
    (Option.value (Option.bind (get "host" injection) string_of_value)
       ~default:"")
    (String.concat ", " names)


(* RequestHeaderToml Debug (browser_computer_use_requirements):
   the header name is shown, the value is always [REDACTED], and
   the parent requirements Debug inherits the redaction. *)
let request_header_debug header =
  Printf.sprintf "RequestHeaderToml { name: %s, value: \"[REDACTED]\" }"
    (T.rust_debug_string
       (Option.value (Option.bind (get "name" header) string_of_value)
          ~default:""))

let rec redact_request_headers = function
  | T.Table entries ->
      T.Table
        (List.map
           (fun (key, value) ->
             if key = "request_headers" then
               match value with
               | T.Array headers ->
                   ( key,
                     T.Array
                       (List.map
                          (function
                            | T.Table fields ->
                                T.Table
                                  (List.map
                                     (fun (k, v) ->
                                       if k = "value" then
                                         (k, T.String "[REDACTED]")
                                       else (k, v))
                                     fields)
                            | other -> other)
                          headers) )
               | other -> (key, other)
             else (key, redact_request_headers value))
           entries)
  | T.Array items -> T.Array (List.map redact_request_headers items)
  | other -> other

let requirements_toml_debug raw = T.to_string (redact_request_headers raw)

(* Exec-policy evaluation over decoded prefix rules
   (execpolicy-rules Policy::check / Evaluation::from_matches):
   the decision is the MOST RESTRICTIVE matched decision
   (allow < prompt < prompt-user < forbidden), never the
   longest match -- a short forbidden rule beats a longer
   prompt rule (round 16; longest-wins was fail-open).
   canonical_matching rules compare tokens caselessly
   (PrefixPattern::tokens_equal; Unicode lowercase here, NFD +
   full case folding upstream).  matched_prefix is the command
   tokens the rule matched, as upstream RuleMatch. *)
type exec_policy_evaluation = {
  matched_decision : string;
  matched_prefix : string list;
  matched_justification : string option;
}

let exec_policy_check rules tokens =
  let severity = function
    | "forbidden" -> 3
    | "prompt-user" -> 2
    | "prompt" -> 1
    | _ -> 0
  in
  let token_equal (rule : exec_prefix_rule) pattern_token token =
    if rule.canonical_matching then
      Codex_config_unicode.lowercase_string pattern_token
      = Codex_config_unicode.lowercase_string token
    else pattern_token = token
  in
  let matches (rule : exec_prefix_rule) =
    let rec go = function
      | [], _ -> true
      | _ :: _, [] -> false
      | p :: ps, t :: ts -> token_equal rule p t && go (ps, ts)
    in
    go (rule.pattern, tokens)
  in
  match List.filter matches rules with
  | [] -> None
  | first :: rest ->
      let best =
        List.fold_left
          (fun best rule ->
            if
              severity rule.decision > severity best.decision
              || (severity rule.decision = severity best.decision
                 && List.length rule.pattern > List.length best.pattern)
            then rule
            else best)
          first rest
      in
      let rec take n = function
        | [] -> []
        | _ when n <= 0 -> []
        | x :: xs -> x :: take (n - 1) xs
      in
      Some
        {
          matched_decision = best.decision;
          matched_prefix = take (List.length best.pattern) tokens;
          matched_justification = best.justification;
        }
