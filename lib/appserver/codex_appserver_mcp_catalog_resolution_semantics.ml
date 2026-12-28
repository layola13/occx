(* Completeness deepening round 19 (appserver line): executable
   1:1 transcription of codex-mcp/src/catalog.rs (956 lines,
   openai/codex 52baeae) — registration sources and precedence,
   key scoping, environment-authority gating, stable-sort winner
   resolution in both exposure modes, conflict reporting, disabled
   name vetoes and requirements denials, EMA admission, legacy name
   projection, and materialized-server rebuilding.  Configs are
   carried as the fields resolution reads.  ococ overlap registered
   only; no ococ code linked. *)

let transcribed_modules = [ ("codex-mcp/src/catalog.rs", 956) ]

let codex_apps_mcp_server_name = "codex_apps"
let default_mcp_server_environment_id = "local"

(* ---------- keys / exposure ---------- *)

type server_key = { name : string; scoped_environment_id : string option }

let unscoped name = { name; scoped_environment_id = None }

let in_environment environment name =
  { name; scoped_environment_id = Some environment }

let key_display key =
  match key.scoped_environment_id with
  | Some environment ->
      Printf.sprintf "%s (environment %s)" key.name environment
  | None -> key.name

(* BTreeMap order: name first, then None < Some environment. *)
let compare_key a b =
  match String.compare a.name b.name with
  | 0 -> (
      match (a.scoped_environment_id, b.scoped_environment_id) with
      | None, None -> 0
      | None, Some _ -> -1
      | Some _, None -> 1
      | Some x, Some y -> String.compare x y)
  | other -> other

type exposure = Legacy | Environment_qualified

let exposure_environment_id exposure key =
  match exposure with
  | Legacy -> None
  | Environment_qualified -> key.scoped_environment_id

(* ---------- attribution / source ---------- *)

type plugin_attribution = {
  plugin_id : string;
  display_name : string;
  agent_plugin : bool;
  host_root : string option;
}

let attribution_new plugin_id display_name =
  { plugin_id; display_name; agent_plugin = false; host_root = None }

let attribution_agent_plugin plugin_id display_name =
  { plugin_id; display_name; agent_plugin = true; host_root = None }

let attribution_with_host_root attribution host_root =
  { attribution with host_root = Some host_root }

type source =
  | Plugin of plugin_attribution
  | Selected_plugin of plugin_attribution
  | Config
  | Compatibility of string
  | Extension of { id : string; host_owned_apps : bool }

let source_is_agent_plugin = function
  | Plugin attribution | Selected_plugin attribution -> attribution.agent_plugin
  | Config | Compatibility _ | Extension _ -> false

type disabled_reason =
  | Requirements of string (* requirement source *)
  | Explicit_and_requirements of string
  | Unknown_reason

type server_config = {
  environment_id : string;
  enabled : bool;
  disabled_reason : disabled_reason option;
  auth_ema : bool;
  transport_http : bool;
  transport : string;
  oauth_ema_registration_bound : bool;
  ema_resolves : bool;
}

let config_default =
  {
    environment_id = default_mcp_server_environment_id;
    enabled = true;
    disabled_reason = None;
    auth_ema = false;
    transport_http = false;
    transport = "stdio";
    oauth_ema_registration_bound = false;
    ema_resolves = false;
  }

let is_local_environment config =
  config.environment_id = default_mcp_server_environment_id

let source_is_host_owned_apps source name config =
  name = codex_apps_mcp_server_name
  && is_local_environment config
  &&
  match source with
  | Compatibility _ -> true
  | Extension { host_owned_apps; _ } -> host_owned_apps
  | Plugin _ | Selected_plugin _ | Config -> false

(* A selected package's disabled policy does not veto a higher
   runtime source reusing the logical name. *)
let disabled_registration_is_name_veto = function
  | Selected_plugin _ -> false
  | Plugin _ | Config | Compatibility _ | Extension _ -> true

(* disable_by_requirements (config): explicit disable is inferred
   from the prior reason, or from already being disabled. *)
let disable_by_requirements config source =
  let explicitly_disabled =
    match config.disabled_reason with
    | Some (Requirements _) -> false
    | Some (Explicit_and_requirements _) -> true
    | Some Unknown_reason | None -> not config.enabled
  in
  {
    config with
    enabled = false;
    disabled_reason =
      Some
        (if explicitly_disabled then Explicit_and_requirements source
         else Requirements source);
  }

(* ---------- precedence / registration ---------- *)

(* Ord: Plugin(Reverse order) < SelectedPlugin(Reverse order) <
   Config < Compatibility < Extension(order).  Earlier plugin /
   selection order outranks later; later extension contribution
   outranks earlier.  Winners are the maximum. *)
type precedence =
  | Plugin_precedence of int
  | Selected_plugin_precedence of int
  | Config_precedence
  | Compatibility_precedence
  | Extension_precedence of int

let precedence_tier = function
  | Plugin_precedence _ -> 0
  | Selected_plugin_precedence _ -> 1
  | Config_precedence -> 2
  | Compatibility_precedence -> 3
  | Extension_precedence _ -> 4

let compare_precedence a b =
  match (a, b) with
  | Plugin_precedence x, Plugin_precedence y -> compare y x
  | Selected_plugin_precedence x, Selected_plugin_precedence y -> compare y x
  | Extension_precedence x, Extension_precedence y -> compare x y
  | _ -> compare (precedence_tier a) (precedence_tier b)

type credential_policy = Host_fallback_allowed | Executor_only

type registration = {
  key : server_key;
  source : source;
  config : server_config;
  credential_policy : credential_policy;
  protocol_mode : string option;
  precedence : precedence;
  request_auth_provider : string option;
  request_hook : string option;
}

(* Key scoping at construction: plugin / selected-plugin and
   executor-only config registrations scope to their environment;
   host config, compatibility and extension stay unscoped. *)
let registration_new ~name ~source ~config ~precedence ~credential_policy =
  let key =
    match source with
    | Plugin _ | Selected_plugin _ -> in_environment config.environment_id name
    | Config when credential_policy = Executor_only ->
        in_environment config.environment_id name
    | Config | Compatibility _ | Extension _ -> unscoped name
  in
  {
    key;
    source;
    config;
    credential_policy;
    protocol_mode = None;
    precedence;
    request_auth_provider = None;
    request_hook = None;
  }

let from_config name config =
  registration_new ~name ~source:Config ~config
    ~precedence:Config_precedence ~credential_policy:Host_fallback_allowed

let from_executor_config name config =
  registration_new ~name ~source:Config ~config
    ~precedence:Config_precedence ~credential_policy:Executor_only

let with_environment_scope registration =
  {
    registration with
    key = in_environment registration.config.environment_id registration.key.name;
  }

let from_plugin name attribution plugin_order config =
  registration_new ~name ~source:(Plugin attribution) ~config
    ~precedence:(Plugin_precedence plugin_order)
    ~credential_policy:Host_fallback_allowed

(* Selected plugin: HTTP credential authority comes from the
   selected root — a non-local source environment makes HTTP
   executor-only; stdio and local roots keep host fallback. *)
let from_selected_plugin name attribution selection_order ~source_environment_id
    config =
  let credential_policy =
    if
      source_environment_id <> default_mcp_server_environment_id
      && config.transport_http
    then Executor_only
    else Host_fallback_allowed
  in
  registration_new ~name ~source:(Selected_plugin attribution) ~config
    ~precedence:(Selected_plugin_precedence selection_order) ~credential_policy

let from_compatibility name id config =
  registration_new ~name ~source:(Compatibility id) ~config
    ~precedence:Compatibility_precedence
    ~credential_policy:Host_fallback_allowed

let from_extension name id contribution_order config =
  registration_new ~name
    ~source:(Extension { id; host_owned_apps = false })
    ~config ~precedence:(Extension_precedence contribution_order)
    ~credential_policy:Host_fallback_allowed

let with_protocol_mode registration protocol_mode =
  { registration with protocol_mode = Some protocol_mode }

let with_request_auth_provider registration auth =
  { registration with request_auth_provider = Some auth }

let with_request_hook registration hook =
  { registration with request_hook = Some hook }

(* Hosted Apps: fixed name, host-owned only when local. *)
let from_hosted_apps id contribution_order config =
  registration_new ~name:codex_apps_mcp_server_name
    ~source:(Extension { id; host_owned_apps = is_local_environment config })
    ~config ~precedence:(Extension_precedence contribution_order)
    ~credential_policy:Host_fallback_allowed

(* ---------- actions / builder ---------- *)

type conflict_action = Register_action of source | Remove_action of source

type conflict = {
  conflict_key : server_key;
  outcome : conflict_action;
  contenders : conflict_action list;
}

type catalog_action =
  | Register of registration
  | Remove of {
      remove_name : string;
      remove_source : source;
      remove_precedence : precedence;
    }

let action_key = function
  | Register registration -> registration.key
  | Remove { remove_name; _ } -> unscoped remove_name

let action_name = function
  | Register registration -> registration.key.name
  | Remove { remove_name; _ } -> remove_name

let action_precedence = function
  | Register registration -> registration.precedence
  | Remove { remove_precedence; _ } -> remove_precedence

let action_conflict_action = function
  | Register registration -> Register_action registration.source
  | Remove { remove_source; _ } -> Remove_action remove_source

type builder = {
  mutable exposure : exposure;
  mutable actions : catalog_action list;
  mutable disabled_server_names : string list;
  mutable requirements_disabled : (string * string) list;
  mutable ema_idp : string option;
}

let builder_new () =
  {
    exposure = Legacy;
    actions = [];
    disabled_server_names = [];
    requirements_disabled = [];
    ema_idp = None;
  }

let set_exposure builder exposure = builder.exposure <- exposure
let enable_ema builder idp = builder.ema_idp <- Some idp

let register builder registration =
  builder.actions <- builder.actions @ [ Register registration ]

let disable builder name =
  if not (List.mem name builder.disabled_server_names) then
    builder.disabled_server_names <-
      List.sort String.compare (name :: builder.disabled_server_names)

let remove_compatibility builder name id =
  builder.actions <-
    builder.actions
    @ [
        Remove
          {
            remove_name = name;
            remove_source = Compatibility id;
            remove_precedence = Compatibility_precedence;
          };
      ]

let remove_extension builder name id contribution_order =
  builder.actions <-
    builder.actions
    @ [
        Remove
          {
            remove_name = name;
            remove_source = Extension { id; host_owned_apps = false };
            remove_precedence = Extension_precedence contribution_order;
          };
      ]

(* ---------- environment authority ---------- *)

type environment_policy = {
  (* None = no server requirements; Some [] = empty (denies plugins) *)
  servers : (string * bool) list option;
  (* plugin id -> (server name -> requirement matches) option *)
  plugins : (string * (string * bool) list option) list option;
}

type environment_authority =
  | Unrestricted
  | Restricted of environment_policy
  | Selected_plugins_only
  | Unavailable

(* Restricted: config/compatibility/extension need a matching server
   requirement when requirements exist; plugins are denied by an
   empty server policy, and otherwise gated by package policy only
   when some plugin declares mcp_servers. *)
let authority_allows authority registration =
  match authority with
  | Unrestricted -> true
  | Selected_plugins_only -> (
      match registration.source with Selected_plugin _ -> true | _ -> false)
  | Unavailable -> false
  | Restricted policy -> (
      match registration.source with
      | Config | Compatibility _ | Extension _ -> (
          match policy.servers with
          | None -> true
          | Some requirements ->
              Option.value
                (List.assoc_opt registration.key.name requirements)
                ~default:false)
      | Plugin attribution | Selected_plugin attribution ->
          let empty_server_policy =
            match policy.servers with Some [] -> true | _ -> false
          in
          if empty_server_policy then false
          else
            match policy.plugins with
            | None -> true
            | Some plugins ->
                if
                  not
                    (List.exists
                       (fun (_, servers) -> servers <> None)
                       plugins)
                then true
                else
                  match List.assoc_opt attribution.plugin_id plugins with
                  | Some (Some requirements) ->
                      Option.value
                        (List.assoc_opt registration.key.name requirements)
                        ~default:false
                  | _ -> false)

(* Controller-owned Apps and already-disabled registrations are not
   attachment-owned and skip authority; denied registrations disable
   by requirements from an unknown source. *)
let apply_environment_authority builder authority_for_environment =
  builder.actions <-
    List.map
      (function
        | Register registration
          when registration.config.enabled
               && not
                    (source_is_host_owned_apps registration.source
                       registration.key.name registration.config) ->
            if
              authority_allows
                (authority_for_environment registration.config.environment_id)
                registration
            then Register registration
            else
              Register
                {
                  registration with
                  config =
                    {
                      registration.config with
                      enabled = false;
                      disabled_reason = Some (Requirements "unknown");
                    };
                }
        | action -> action)
      builder.actions

(* ---------- resolution ---------- *)

type resolved_server = {
  resolved_key : server_key;
  resolved_source : source;
  resolved_config : server_config;
  resolved_credential_policy : credential_policy;
  resolved_protocol_mode : string option;
  resolved_request_auth_provider : string option;
  resolved_request_hook : string option;
}

type resolved_catalog = {
  catalog_exposure : exposure;
  catalog_actions : catalog_action list;
  catalog_disabled_names : string list;
  catalog_requirements_disabled : (string * string) list;
  catalog_ema_idp : string option;
  servers : (server_key * resolved_server) list;
  catalog_conflicts : conflict list;
}

let sorted_by_key entries =
  List.sort (fun (a, _) (b, _) -> compare_key a b) entries

let build builder =
  (* Source actions stay unbound so later revisions resolve afresh:
     EMA registration bindings clear before sorting. *)
  let actions =
    List.map
      (function
        | Register registration ->
            Register
              {
                registration with
                config =
                  {
                    registration.config with
                    oauth_ema_registration_bound = false;
                  };
              }
        | action -> action)
      builder.actions
  in
  (* Stable sort: action order breaks precedence ties, later wins. *)
  let actions =
    List.stable_sort
      (fun a b -> compare_precedence (action_precedence a) (action_precedence b))
      actions
  in
  let winners = ref [] in
  let by_key_and_tier = ref [] in
  let winner_get key = List.assoc_opt key !winners in
  List.iter
    (fun action ->
      let key =
        match builder.exposure with
        | Legacy -> unscoped (action_name action)
        | Environment_qualified -> action_key action
      in
      (* Legacy: preserve the first executor's scoped config server;
         it may replace a same-environment plugin, nothing else. *)
      let skip =
        builder.exposure = Legacy
        &&
        match action with
        | Register registration
          when registration.source = Config
               && registration.key.scoped_environment_id <> None -> (
            match winner_get key with
            | Some (Register previous) ->
                let replaces_plugin =
                  (match previous.source with
                   | Plugin _ | Selected_plugin _ -> true
                   | _ -> false)
                  && previous.config.environment_id
                     = registration.config.environment_id
                in
                not replaces_plugin
            | Some (Remove _) -> true
            | None -> false)
        | _ -> false
      in
      if not skip then (
        winners :=
          (key, action)
          :: List.filter (fun (existing, _) -> existing <> key) !winners;
        let tier = precedence_tier (action_precedence action) in
        let group_key = (key, tier) in
        let group =
          Option.value (List.assoc_opt group_key !by_key_and_tier) ~default:[]
        in
        by_key_and_tier :=
          (group_key, group @ [ action ])
          :: List.filter (fun (existing, _) -> existing <> group_key)
               !by_key_and_tier))
    actions;
  (* Thread-wide entries override scoped peers at equal or higher
     precedence. *)
  let overridden =
    List.filter_map
      (fun (key, action) ->
        match action with
        | Register registration when key.scoped_environment_id <> None -> (
            match winner_get (unscoped registration.key.name) with
            | Some unscoped_action
              when compare_precedence (action_precedence unscoped_action)
                     registration.precedence
                   >= 0 ->
                Some key
            | _ -> None)
        | _ -> None)
      !winners
  in
  winners :=
    List.filter (fun (key, _) -> not (List.mem key overridden)) !winners;
  (* Conflicts: same (key, tier) groups of 2+, outcome from the
     winner at the key or its unscoped name; no winner, no report.
     Report order is BTreeMap (key, tier) order. *)
  let conflicts =
    !by_key_and_tier
    |> List.sort (fun ((key_a, tier_a), _) ((key_b, tier_b), _) ->
           match compare_key key_a key_b with
           | 0 -> compare tier_a tier_b
           | other -> other)
    |> List.filter_map (fun ((key, _), group) ->
           if List.length group < 2 then None
           else
             let outcome_action =
               match winner_get key with
               | Some _ as found -> found
               | None -> winner_get (unscoped (action_name (List.hd group)))
             in
             Option.map
               (fun outcome ->
                 {
                   conflict_key = key;
                   outcome = action_conflict_action outcome;
                   contenders = List.map action_conflict_action group;
                 })
               outcome_action)
  in
  let disabled_names = ref builder.disabled_server_names in
  let requirements_disabled = ref builder.requirements_disabled in
  let add_disabled name =
    if not (List.mem name !disabled_names) then
      disabled_names := List.sort String.compare (name :: !disabled_names)
  in
  let servers =
    !winners
    |> List.sort (fun (a, _) (b, _) -> compare_key a b)
    |> List.filter_map (fun (key, action) ->
           match action with
           | Remove _ -> None
           | Register registration ->
               let name = registration.key.name in
               let config = ref registration.config in
               (* Persist a disabled winner as a name veto unless it
                  is scoped, selected-plugin, or plugin EMA. *)
               let persist_disabled_name =
                 key.scoped_environment_id = None
                 && disabled_registration_is_name_veto registration.source
                 && not
                      ((match registration.source with
                        | Plugin _ | Selected_plugin _ -> true
                        | _ -> false)
                      && !config.auth_ema)
               in
               if (not !config.enabled) && persist_disabled_name then
                 (match !config.disabled_reason with
                  | Some (Requirements source)
                  | Some (Explicit_and_requirements source) ->
                      requirements_disabled :=
                        (name, source)
                        :: List.remove_assoc name !requirements_disabled;
                      if
                        match !config.disabled_reason with
                        | Some (Explicit_and_requirements _) -> true
                        | _ -> false
                      then add_disabled name
                  | Some Unknown_reason | None -> add_disabled name);
               if List.mem name !disabled_names then
                 config := { !config with enabled = false };
               (* Only trusted Apps ignore a prior requirements
                  denial; it stays recorded for later replacements. *)
               (if
                  (not
                     (source_is_host_owned_apps registration.source name
                        !config))
                  && List.mem_assoc name !requirements_disabled
                then
                  config :=
                    disable_by_requirements !config
                      (List.assoc name !requirements_disabled));
               (* EMA: config source plus a resolvable IdP binding;
                  denial never becomes a persistent veto. *)
               (if !config.auth_ema then
                  let allowed =
                    registration.source = Config
                    && builder.ema_idp <> None && !config.ema_resolves
                  in
                  config :=
                    { !config with enabled = !config.enabled && allowed });
               Some
                 ( registration.key,
                   {
                     resolved_key = registration.key;
                     resolved_source = registration.source;
                     resolved_config = !config;
                     resolved_credential_policy =
                       registration.credential_policy;
                     resolved_protocol_mode = registration.protocol_mode;
                     resolved_request_auth_provider =
                       registration.request_auth_provider;
                     resolved_request_hook = registration.request_hook;
                   } ))
    |> sorted_by_key
  in
  {
    catalog_exposure = builder.exposure;
    catalog_actions = actions;
    catalog_disabled_names = !disabled_names;
    catalog_requirements_disabled = !requirements_disabled;
    catalog_ema_idp = builder.ema_idp;
    servers;
    catalog_conflicts = conflicts;
  }

let build_with_environment_authority builder authority_for_environment =
  apply_environment_authority builder authority_for_environment;
  build builder

(* ---------- resolved catalog queries ---------- *)

let server catalog key = List.assoc_opt key catalog.servers

(* Legacy name resolution: unscoped winner first, else the first
   action (in sorted order) whose key still wins. *)
let resolve_server_name catalog name =
  match List.find_opt (fun (key, _) -> key = unscoped name) catalog.servers with
  | Some (key, _) -> Some key
  | None ->
      List.find_map
        (fun action ->
          if action_name action = name then
            Option.map fst
              (List.find_opt
                 (fun (key, _) -> key = action_key action)
                 catalog.servers)
          else None)
        catalog.catalog_actions

let server_by_name catalog name =
  Option.bind (resolve_server_name catalog name) (server catalog)

let resolve_server_key catalog name environment_id =
  match environment_id with
  | Some environment -> in_environment environment name
  | None ->
      Option.value (resolve_server_name catalog name) ~default:(unscoped name)

(* Name-only projection omits shadowed peers; an unresolved scoped
   key projects only when unscoped. *)
let legacy_server_name catalog key =
  match resolve_server_name catalog key.name with
  | Some resolved -> if resolved = key then Some resolved.name else None
  | None ->
      if key.scoped_environment_id = None then Some key.name else None

let configured_servers catalog =
  List.filter_map
    (fun (key, resolved) ->
      Option.map
        (fun name -> (name, resolved.resolved_config))
        (legacy_server_name catalog key))
    catalog.servers

let has_same_servers a b =
  a.catalog_exposure = b.catalog_exposure && a.servers = b.servers
  && a.catalog_ema_idp = b.catalog_ema_idp

let to_builder catalog =
  {
    exposure = catalog.catalog_exposure;
    actions = catalog.catalog_actions;
    disabled_server_names = catalog.catalog_disabled_names;
    requirements_disabled = catalog.catalog_requirements_disabled;
    ema_idp = catalog.catalog_ema_idp;
  }

let plugin_attributions_by_server catalog =
  List.filter_map
    (fun (key, resolved) ->
      match resolved.resolved_source with
      | Plugin attribution | Selected_plugin attribution ->
          Some (key, attribution)
      | Config | Compatibility _ | Extension _ -> None)
    catalog.servers

let selected_plugin_server_keys catalog =
  List.filter_map
    (fun (key, resolved) ->
      match resolved.resolved_source with
      | Selected_plugin _ -> Some key
      | _ -> None)
    catalog.servers

(* Materialized rebuild: precedence resets to the source tier head,
   scope reapplies, protocol mode carries, and in-process
   credentials drop (disabling the server) when transport changed.
   A materialized name with no registration panics upstream. *)
let materialized_panic = "materialized MCP server must have a catalog registration"

let with_materialized_servers catalog materialized =
  let builder =
    {
      exposure = catalog.catalog_exposure;
      actions = [];
      disabled_server_names = catalog.catalog_disabled_names;
      requirements_disabled = catalog.catalog_requirements_disabled;
      ema_idp = catalog.catalog_ema_idp;
    }
  in
  let missing = ref None in
  List.iter
    (fun (name, config) ->
      match server_by_name catalog name with
      | None -> if !missing = None then missing := Some name
      | Some previous ->
          let precedence =
            match previous.resolved_source with
            | Plugin _ -> Plugin_precedence 0
            | Selected_plugin _ -> Selected_plugin_precedence 0
            | Config -> Config_precedence
            | Compatibility _ -> Compatibility_precedence
            | Extension _ -> Extension_precedence 0
          in
          let registration =
            registration_new ~name:previous.resolved_key.name
              ~source:previous.resolved_source ~config ~precedence
              ~credential_policy:previous.resolved_credential_policy
          in
          let registration =
            if previous.resolved_key.scoped_environment_id <> None then
              with_environment_scope registration
            else registration
          in
          let registration =
            { registration with protocol_mode = previous.resolved_protocol_mode }
          in
          let registration =
            if
              previous.resolved_request_auth_provider <> None
              || previous.resolved_request_hook <> None
            then
              if config.transport <> previous.resolved_config.transport then
                {
                  registration with
                  config = { registration.config with enabled = false };
                }
              else
                {
                  registration with
                  request_auth_provider =
                    previous.resolved_request_auth_provider;
                  request_hook = previous.resolved_request_hook;
                }
            else registration
          in
          register builder registration)
    materialized;
  match !missing with
  | Some _ -> Error materialized_panic
  | None -> Ok (build builder)
