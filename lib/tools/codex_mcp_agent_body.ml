(* Live rmcp/AgentControl execution backend body semantics
   (tools side, round 13): the codex-mcp catalog/runtime
   publication bodies and the agent spawn/role/child-config/
   fork-history bodies beneath round 4's rmcp/AgentControl
   semantics and round 9's live objects, transcribed 1:1 as
   pure steps over injected results. No server is started,
   no thread spawned, no credential read here (hard rule to
   2026-12-24 07:36 CST).

   Upstream, by section:
   1. codex-mcp/src/catalog.rs -- registration sources,
      precedence tiers, key scoping, builder actions,
      environment authority, build() winner/conflict/disabled
      /EMA resolution, resolved catalog lookups and
      materialization.
   2. codex-mcp/src/runtime.rs -- McpRuntime publication
      (replace/replace_fresh/retry), publication gate,
      reconnect guard, auth owner/generation matching,
      binding cache, resource-cache generation, hosted-apps
      gate. Credential values are never represented, only
      match/mismatch outcomes.
   3. core/src/agent/child_config.rs -- spawn config
      preparation order, model/effort/service-tier
      resolution and wording.
   4. core/src/agent/role.rs -- role resolution, bounded
      overrides (reduce-only features/skills), built-in
      roles, spawn-tool role description rendering.
   5. core/src/agent/history.rs -- forked rollout
      sanitization, fork-prefix/referenced-fork projection.
   6. Precision edges: precedence tie-breaks, disabled-name
      persistence, EMA non-veto, binding cache identity.

   ococ reuse: Codex_mcp_rmcp / Codex_agent_control /
   Codex_agent_control_session decision types reused unchanged;
   ococ lib/mcp*.ml, agent.ml, claude_agent*.ml carry
   opencode semantics and are not reused. *)

module Rmcp = Codex_mcp_rmcp
module Control = Codex_agent_control

(* ============================================================ *)
(* 1. catalog.rs                                                *)
(* ============================================================ *)

let codex_apps_mcp_server_name = "codex_apps"
let default_mcp_server_environment_id = "local"

type server_exposure = Exposure_legacy | Exposure_environment_qualified

(* Legacy is the default; exposure selects presentation, keys
   are identical in either mode. environment_id shown beside
   a server: Legacy always None, qualified = scoped env. *)
let exposure_environment_id exposure scoped_env =
  match exposure with
  | Exposure_legacy -> None
  | Exposure_environment_qualified -> scoped_env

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

type server_source =
  | Source_plugin of plugin_attribution
  | Source_selected_plugin of plugin_attribution
  | Source_config
  | Source_compatibility of string
  | Source_extension of { id : string; host_owned_apps : bool }

let source_is_agent_plugin = function
  | Source_plugin a | Source_selected_plugin a -> a.agent_plugin
  | Source_config | Source_compatibility _ | Source_extension _ -> false

(* is_host_owned_apps: exact name + local environment +
   Compatibility or Extension{host_owned_apps:true}. A
   config/plugin server merely named codex_apps is not. *)
let source_is_host_owned_apps source ~name ~is_local_environment =
  name = codex_apps_mcp_server_name && is_local_environment
  &&
  match source with
  | Source_compatibility _ -> true
  | Source_extension { host_owned_apps; _ } -> host_owned_apps
  | Source_plugin _ | Source_selected_plugin _ | Source_config -> false

(* A selected package's disabled policy is not a name veto
   over higher runtime sources; every other source is. *)
let disabled_registration_is_name_veto = function
  | Source_selected_plugin _ -> false
  | _ -> true

(* RegistrationPrecedence Ord: Plugin(Reverse(order)) <
   SelectedPlugin(Reverse(order)) < Config < Compatibility
   < Extension(order). Later (greater) wins in build();
   within Plugin/SelectedPlugin the SMALLER order is
   greater (Reverse), within Extension the LARGER
   contribution order is greater. tier(): 0..4 in the same
   sequence, used for conflict grouping. *)
type precedence =
  | Prec_plugin of int
  | Prec_selected_plugin of int
  | Prec_config
  | Prec_compatibility
  | Prec_extension of int

let precedence_tier = function
  | Prec_plugin _ -> 0
  | Prec_selected_plugin _ -> 1
  | Prec_config -> 2
  | Prec_compatibility -> 3
  | Prec_extension _ -> 4

let compare_precedence a b =
  let ta = precedence_tier a and tb = precedence_tier b in
  if ta <> tb then compare ta tb
  else
    match (a, b) with
    | Prec_plugin x, Prec_plugin y -> compare y x
    | Prec_selected_plugin x, Prec_selected_plugin y -> compare y x
    | Prec_extension x, Prec_extension y -> compare x y
    | _ -> 0

type credential_policy = Host_fallback_allowed | Executor_only

type transport_kind = Transport_stdio | Transport_streamable_http

(* Registration config projection: only the fields catalog
   resolution reads. [matches_requirement] and EMA
   registration resolution are config-line predicates,
   injected as booleans. *)
type server_config_view = {
  environment_id : string;
  is_local_environment : bool;
  transport : transport_kind;
  mutable enabled : bool;
  mutable disabled_reason : disabled_reason option;
  auth_is_ema : bool;
  matches_requirement : bool;
  ema_registration_resolves : bool;
  transport_identity : string;
}

and disabled_reason =
  | Disabled_requirements of string (* RequirementSource label *)
  | Disabled_explicit_and_requirements of string
  | Disabled_unknown

type server_key = { key_name : string; scoped_environment_id : string option }

let key_unscoped name = { key_name = name; scoped_environment_id = None }

let key_in_environment environment_id name =
  { key_name = name; scoped_environment_id = Some environment_id }

type registration = {
  mutable reg_key : server_key;
  reg_source : server_source;
  reg_config : server_config_view;
  reg_credential_policy : credential_policy;
  reg_precedence : precedence;
  mutable reg_protocol_mode : string option;
  mutable reg_has_auth_provider : bool;
  mutable reg_has_request_hook : bool;
}

(* Key scoping in Registration::new: Plugin/SelectedPlugin
   always environment-scoped by config.environment_id;
   Config scoped only when ExecutorOnly (executor config);
   Config/Compatibility/Extension otherwise unscoped. *)
let registration_new ~name ~source ~config ~precedence ~credential_policy =
  let reg_key =
    match source with
    | Source_plugin _ | Source_selected_plugin _ ->
        key_in_environment config.environment_id name
    | Source_config when credential_policy = Executor_only ->
        key_in_environment config.environment_id name
    | Source_config | Source_compatibility _ | Source_extension _ ->
        key_unscoped name
  in
  { reg_key; reg_source = source; reg_config = config;
    reg_credential_policy = credential_policy; reg_precedence = precedence;
    reg_protocol_mode = None; reg_has_auth_provider = false;
    reg_has_request_hook = false }

let registration_from_config name config =
  registration_new ~name ~source:Source_config ~config
    ~precedence:Prec_config ~credential_policy:Host_fallback_allowed

let registration_from_executor_config name config =
  registration_new ~name ~source:Source_config ~config
    ~precedence:Prec_config ~credential_policy:Executor_only

(* with_environment_scope rekeys by config environment,
   keeping the name; applied after construction. *)
let registration_with_environment_scope reg =
  reg.reg_key <-
    key_in_environment reg.reg_config.environment_id reg.reg_key.key_name;
  reg

let registration_from_plugin name attribution plugin_order config =
  registration_new ~name ~source:(Source_plugin attribution) ~config
    ~precedence:(Prec_plugin plugin_order)
    ~credential_policy:Host_fallback_allowed

(* Selected plugin: ExecutorOnly only when the SOURCE
   environment is non-default AND transport is streamable
   HTTP; stdio or local source keeps host fallback. *)
let registration_from_selected_plugin name attribution selection_order
    ~source_environment_id config =
  let credential_policy =
    if source_environment_id <> default_mcp_server_environment_id
       && config.transport = Transport_streamable_http
    then Executor_only
    else Host_fallback_allowed
  in
  registration_new ~name ~source:(Source_selected_plugin attribution)
    ~config ~precedence:(Prec_selected_plugin selection_order)
    ~credential_policy

let registration_from_compatibility name id config =
  registration_new ~name ~source:(Source_compatibility id) ~config
    ~precedence:Prec_compatibility
    ~credential_policy:Host_fallback_allowed

let registration_from_extension name id contribution_order config =
  registration_new ~name
    ~source:(Source_extension { id; host_owned_apps = false })
    ~config ~precedence:(Prec_extension contribution_order)
    ~credential_policy:Host_fallback_allowed

(* Hosted apps: name forced to codex_apps, host_owned_apps
   captured from config locality at registration time. *)
let registration_from_hosted_apps id contribution_order config =
  registration_new ~name:codex_apps_mcp_server_name
    ~source:
      (Source_extension
         { id; host_owned_apps = config.is_local_environment })
    ~config ~precedence:(Prec_extension contribution_order)
    ~credential_policy:Host_fallback_allowed

type catalog_action =
  | Action_register of registration
  | Action_remove of {
      name : string;
      source : server_source;
      precedence : precedence;
    }

let action_key = function
  | Action_register reg -> reg.reg_key
  | Action_remove { name; _ } -> key_unscoped name

let action_name = function
  | Action_register reg -> reg.reg_key.key_name
  | Action_remove { name; _ } -> name

let action_precedence = function
  | Action_register reg -> reg.reg_precedence
  | Action_remove { precedence; _ } -> precedence

type conflict_action =
  | Conflict_register of server_source
  | Conflict_remove of server_source

let action_conflict_action = function
  | Action_register reg -> Conflict_register reg.reg_source
  | Action_remove { source; _ } -> Conflict_remove source

type catalog_builder = {
  mutable exposure : server_exposure;
  mutable actions : catalog_action list;
  mutable disabled_server_names : string list; (* BTreeSet *)
  mutable requirements_disabled : (string * string) list; (* BTreeMap *)
  mutable ema_idp_present : bool;
}

let new_builder () =
  { exposure = Exposure_legacy; actions = [];
    disabled_server_names = []; requirements_disabled = [];
    ema_idp_present = false }

let builder_register b reg =
  b.actions <- b.actions @ [ Action_register reg ]

let builder_disable b name =
  if not (List.mem name b.disabled_server_names) then
    b.disabled_server_names <-
      List.sort compare (name :: b.disabled_server_names)

let builder_remove_compatibility b name id =
  b.actions <-
    b.actions
    @ [ Action_remove
          { name; source = Source_compatibility id;
            precedence = Prec_compatibility } ]

let builder_remove_extension b name id contribution_order =
  b.actions <-
    b.actions
    @ [ Action_remove
          { name;
            source = Source_extension { id; host_owned_apps = false };
            precedence = Prec_extension contribution_order } ]

(* Environment authority, applied BEFORE build() and only to
   enabled, non-host-owned-apps registrations (controller
   Apps and existing managed denials are not attachment-
   owned). Unrestricted allows; SelectedPluginsOnly allows
   only SelectedPlugin; Unavailable denies; Restricted:
   Config/Compatibility/Extension need the server policy to
   be absent or contain a matching requirement for the
   name; Plugin/SelectedPlugin are denied by an empty
   server policy, else need package policy (when any plugin
   declares mcp_servers) to contain a matching requirement
   under the attribution plugin id. Denial sets enabled :=
   false, disabled_reason := Requirements{Unknown}. *)
type environment_authority =
  | Authority_unrestricted
  | Authority_selected_plugins_only
  | Authority_unavailable
  | Authority_restricted of {
      servers_policy : [ `Absent | `Empty | `Present_matching
                         | `Present_not_matching ];
      plugins_policy : [ `Absent_or_none_declared | `Matching
                         | `Not_matching ];
    }

let authority_allows authority reg =
  if (not reg.reg_config.enabled)
     || source_is_host_owned_apps reg.reg_source
          ~name:reg.reg_key.key_name
          ~is_local_environment:reg.reg_config.is_local_environment
  then true (* untouched, not "allowed" *)
  else
    match authority with
    | Authority_unrestricted -> true
    | Authority_selected_plugins_only ->
        (match reg.reg_source with Source_selected_plugin _ -> true
         | _ -> false)
    | Authority_unavailable -> false
    | Authority_restricted { servers_policy; plugins_policy } -> (
        match reg.reg_source with
        | Source_config | Source_compatibility _ | Source_extension _ ->
            servers_policy = `Absent || servers_policy = `Present_matching
        | Source_plugin _ | Source_selected_plugin _ ->
            servers_policy <> `Empty
            && (plugins_policy = `Absent_or_none_declared
               || plugins_policy = `Matching))

let apply_environment_authority b authority_for =
  List.iter
    (function
      | Action_register reg ->
          if reg.reg_config.enabled
             && (not
                   (source_is_host_owned_apps reg.reg_source
                      ~name:reg.reg_key.key_name
                      ~is_local_environment:
                        reg.reg_config.is_local_environment))
             && not (authority_allows (authority_for reg) reg)
          then begin
            reg.reg_config.enabled <- false;
            reg.reg_config.disabled_reason <-
              Some (Disabled_requirements "unknown")
          end
      | Action_remove _ -> ())
    b.actions

(* disable_by_requirements (config mcp_types): explicitly
   disabled is preserved as ExplicitAndRequirements;
   Requirements-only stays Requirements; Unknown/None counts
   explicit iff currently disabled. Source is replaced. *)
let disable_by_requirements config source =
  let explicitly_disabled =
    match config.disabled_reason with
    | Some (Disabled_requirements _) -> false
    | Some (Disabled_explicit_and_requirements _) -> true
    | Some Disabled_unknown | None -> not config.enabled
  in
  config.enabled <- false;
  config.disabled_reason <-
    Some
      (if explicitly_disabled then
         Disabled_explicit_and_requirements source
       else Disabled_requirements source)

type resolved_server = {
  resolved_key : server_key;
  resolved_source : server_source;
  resolved_config : server_config_view;
  resolved_credential_policy : credential_policy;
  resolved_protocol_mode : string option;
  resolved_has_auth_provider : bool;
  resolved_has_request_hook : bool;
}

type server_conflict = {
  conflict_key : server_key;
  conflict_outcome : conflict_action;
  conflict_contenders : conflict_action list;
}

type resolved_catalog = {
  catalog_exposure : server_exposure;
  catalog_actions : catalog_action list;
  catalog_disabled_names : string list;
  catalog_requirements_disabled : (string * string) list;
  catalog_ema_idp_present : bool;
  catalog_servers : (server_key * resolved_server) list;
  catalog_conflicts : server_conflict list;
}

let compare_key a b =
  match compare a.scoped_environment_id b.scoped_environment_id with
  | 0 -> compare a.key_name b.key_name
  | c -> c

(* build() order:
   1. clear oauth.ema_registration on every registration
      (actions stay unbound for later revisions);
   2. stable sort actions by precedence (action order is
      the equal-precedence tie-breaker, later wins);
   3. winners keyed by exposure: Legacy collapses to
      unscoped(name), qualified keeps the action key;
      Legacy executor-Config guard: a scoped Config action
      does not replace an existing winner unless the winner
      is a Plugin/SelectedPlugin from the SAME environment
      (first executor preserved; skipped actions also do
      not enter conflict groups);
   4. thread-wide override sweep: a scoped winner is
      removed when an unscoped winner of the same name has
      precedence >= the scoped registration's;
   5. conflicts: (key,tier) groups with >= 2 actions, in
      BTreeMap (key,tier) order; outcome from the winner
      at the group key or the unscoped name; groups whose
      winner vanished are skipped;
   6. per winner in BTreeMap key order: disabled-name
      persistence, name veto, requirements denial, EMA
      gate (below); Remove winners produce no server but
      still consumed the key. *)
let catalog_build b =
  let sorted =
    List.stable_sort
      (fun x y -> compare_precedence (action_precedence x)
                    (action_precedence y))
      b.actions
  in
  let winners = ref [] in
  let groups = ref [] in
  let winner_get key =
    List.find_opt (fun (k, _) -> compare_key k key = 0) !winners
    |> Option.map snd
  in
  List.iter
    (fun action ->
      let key =
        match b.exposure with
        | Exposure_legacy -> key_unscoped (action_name action)
        | Exposure_environment_qualified -> action_key action
      in
      let skip =
        b.exposure = Exposure_legacy
        &&
        match action with
        | Action_register reg
          when reg.reg_source = Source_config
               && reg.reg_key.scoped_environment_id <> None -> (
            match winner_get key with
            | None -> false
            | Some (Action_register prev) ->
                let replaces_plugin =
                  (match prev.reg_source with
                   | Source_plugin _ | Source_selected_plugin _ -> true
                   | _ -> false)
                  && prev.reg_config.environment_id
                     = reg.reg_config.environment_id
                in
                not replaces_plugin
            | Some (Action_remove _) -> true)
        | _ -> false
      in
      if not skip then begin
        winners :=
          (key, action)
          :: List.filter (fun (k, _) -> compare_key k key <> 0) !winners;
        let tier = precedence_tier (action_precedence action) in
        let existing =
          List.assoc_opt (key, tier)
            (List.map (fun (kt, acts) -> (kt, acts)) !groups)
        in
        groups :=
          ((key, tier),
           (match existing with Some acts -> acts @ [ action ]
            | None -> [ action ]))
          :: List.filter
               (fun ((k, t), _) -> not (compare_key k key = 0 && t = tier))
               !groups
      end)
    sorted;
  (* override sweep *)
  let overridden =
    List.filter_map
      (fun (key, action) ->
        match action with
        | Action_register reg
          when key.scoped_environment_id <> None -> (
            match winner_get (key_unscoped reg.reg_key.key_name) with
            | Some unscoped
              when compare_precedence (action_precedence unscoped)
                     reg.reg_precedence
                   >= 0 ->
                Some key
            | _ -> None)
        | _ -> None)
      !winners
  in
  winners :=
    List.filter
      (fun (k, _) ->
        not (List.exists (fun o -> compare_key o k = 0) overridden))
      !winners;
  let sorted_winners =
    List.sort (fun (a, _) (c, _) -> compare_key a c) !winners
  in
  let conflicts =
    !groups
    |> List.sort (fun ((k1, t1), _) ((k2, t2), _) ->
           match compare_key k1 k2 with 0 -> compare t1 t2 | c -> c)
    |> List.filter_map (fun ((key, _tier), actions) ->
           if List.length actions < 2 then None
           else
             let outcome =
               match winner_get key with
               | Some a -> Some a
               | None -> winner_get (key_unscoped (action_name
                                                     (List.hd actions)))
             in
             Option.map
               (fun winner ->
                 { conflict_key = key;
                   conflict_outcome = action_conflict_action winner;
                   conflict_contenders =
                     List.map action_conflict_action actions })
               outcome)
  in
  let disabled_names = ref b.disabled_server_names in
  let requirements_disabled = ref b.requirements_disabled in
  let servers =
    List.filter_map
      (fun (key, action) ->
        match action with
        | Action_remove _ -> None
        | Action_register reg ->
            let name = reg.reg_key.key_name in
            (* persist_disabled_name: unscoped winner key,
               veto source, and not plugin EMA (EMA denial
               must not become a persistent veto) *)
            let persist =
              key.scoped_environment_id = None
              && disabled_registration_is_name_veto reg.reg_source
              && not
                   ((match reg.reg_source with
                     | Source_plugin _ | Source_selected_plugin _ -> true
                     | _ -> false)
                   && reg.reg_config.auth_is_ema)
            in
            if (not reg.reg_config.enabled) && persist then begin
              match reg.reg_config.disabled_reason with
              | Some (Disabled_requirements source) ->
                  requirements_disabled :=
                    (name, source)
                    :: List.remove_assoc name !requirements_disabled
              | Some (Disabled_explicit_and_requirements source) ->
                  requirements_disabled :=
                    (name, source)
                    :: List.remove_assoc name !requirements_disabled;
                  if not (List.mem name !disabled_names) then
                    disabled_names := name :: !disabled_names
              | Some Disabled_unknown | None ->
                  if not (List.mem name !disabled_names) then
                    disabled_names := name :: !disabled_names
            end;
            if List.mem name !disabled_names then
              reg.reg_config.enabled <- false;
            (* trusted Apps ignore a previous requirements
               denial, but it is retained for replacements *)
            if (not
                  (source_is_host_owned_apps reg.reg_source ~name
                     ~is_local_environment:
                       reg.reg_config.is_local_environment))
               && List.mem_assoc name !requirements_disabled
            then
              disable_by_requirements reg.reg_config
                (List.assoc name !requirements_disabled);
            if reg.reg_config.auth_is_ema then begin
              let allowed =
                reg.reg_source = Source_config && b.ema_idp_present
                && reg.reg_config.ema_registration_resolves
              in
              reg.reg_config.enabled <-
                reg.reg_config.enabled && allowed
            end;
            Some
              ( reg.reg_key,
                { resolved_key = reg.reg_key;
                  resolved_source = reg.reg_source;
                  resolved_config = reg.reg_config;
                  resolved_credential_policy = reg.reg_credential_policy;
                  resolved_protocol_mode = reg.reg_protocol_mode;
                  resolved_has_auth_provider = reg.reg_has_auth_provider;
                  resolved_has_request_hook = reg.reg_has_request_hook } ))
      sorted_winners
  in
  { catalog_exposure = b.exposure;
    catalog_actions = b.actions;
    catalog_disabled_names = List.sort compare !disabled_names;
    catalog_requirements_disabled = !requirements_disabled;
    catalog_ema_idp_present = b.ema_idp_present;
    catalog_servers =
      List.sort (fun (a, _) (c, _) -> compare_key a c) servers;
    catalog_conflicts = conflicts }

(* Resolved lookups: server() is exact-key; server_by_name
   resolves unscoped first, else the first action (in
   original action order) whose key won; resolve_server_key
   with an environment always scopes, without one falls
   back to unscoped(name) when unresolved. legacy_server_
   name omits shadowed peers. configured_servers projects
   through legacy names only. has_same_servers compares
   exposure + servers + ema_idp (not actions/conflicts). *)
let catalog_server catalog key =
  List.find_opt (fun (k, _) -> compare_key k key = 0)
    catalog.catalog_servers
  |> Option.map snd

let catalog_resolve_server_name catalog name =
  let unscoped = key_unscoped name in
  if List.exists (fun (k, _) -> compare_key k unscoped = 0)
       catalog.catalog_servers
  then Some unscoped
  else
    List.find_map
      (fun action ->
        if action_name action = name then
          let k = action_key action in
          if List.exists (fun (kk, _) -> compare_key kk k = 0)
               catalog.catalog_servers
          then Some k
          else None
        else None)
      catalog.catalog_actions

let catalog_resolve_server_key catalog name environment_id =
  match environment_id with
  | Some env -> key_in_environment env name
  | None ->
      Option.value (catalog_resolve_server_name catalog name)
        ~default:(key_unscoped name)

let catalog_legacy_server_name catalog key =
  match catalog_resolve_server_name catalog key.key_name with
  | Some resolved ->
      if compare_key resolved key = 0 then Some resolved.key_name
      else None
  | None ->
      if key.scoped_environment_id = None then Some key.key_name
      else None

(* with_materialized_servers: every materialized name must
   already resolve (panic wording upstream); precedence is
   rebuilt per source tier with order 0 (Plugin Reverse(0),
   SelectedPlugin Reverse(0), Extension(0)); scoped keys
   re-scoped; protocol mode carried; auth provider / hook
   carried only when transport identity is unchanged,
   otherwise the registration is disabled (credentials
   cannot retarget). Disabled/requirements/EMA state is
   carried into the new builder. *)
let materialized_missing_panic =
  "materialized MCP server must have a catalog registration"

let materialized_precedence = function
  | Source_plugin _ -> Prec_plugin 0
  | Source_selected_plugin _ -> Prec_selected_plugin 0
  | Source_config -> Prec_config
  | Source_compatibility _ -> Prec_compatibility
  | Source_extension _ -> Prec_extension 0

let plugin_attributions_by_server catalog =
  List.filter_map
    (fun (key, server) ->
      match server.resolved_source with
      | Source_plugin a | Source_selected_plugin a -> Some (key, a)
      | _ -> None)
    catalog.catalog_servers

let selected_plugin_server_keys catalog =
  List.filter_map
    (fun (key, server) ->
      match server.resolved_source with
      | Source_selected_plugin _ -> Some key
      | _ -> None)
    catalog.catalog_servers

(* ============================================================ *)
(* 2. runtime.rs                                                *)
(* ============================================================ *)

type startup_policy =
  | Startup_eager
  | Startup_eager_without_apps_reconnect
  | Startup_defer_cached_stdio
  | Startup_defer_cached_servers
  | Startup_retry_failed_http

type tool_startup = Tool_wait | Tool_skip_dormant_repl_cleanup

(* Publication gate: pending() starts false; wait returns
   true immediately for already_published, else loops until
   true (winning publication) or sender dropped (false).
   Only the winning candidate opens its gate. *)
type publication_gate = Gate_published | Gate_pending of bool ref
                      | Gate_dropped

let publication_gate_wait = function
  | Gate_published -> Some true
  | Gate_pending published -> if !published then Some true else None
  | Gate_dropped -> Some false

(* Reconnect guard: replace() swaps reconnect_pending to
   false claiming it; reuse_previous = !claimed; guard drop
   restores pending=true only if still claimed (publish
   panicked / early return); success clears claimed first.
   reconnect_on_next_refresh sets pending (Release).
   replace_fresh always reuse_previous=false, then hard-
   refreshes the Apps tools cache. retry_failed_http_
   startups: only when a startup_input exists and a due
   HTTP retry exists; republishes a clone with policy
   RetryFailedHttp and reuse_previous=true; publish keeps
   the PREVIOUS startup_input for RetryFailedHttp. *)
type reconnect_guard = { mutable claimed : bool }

let replace_reuse_previous ~reconnect_pending =
  not reconnect_pending

let reconnect_guard_drop guard ~pending =
  if guard.claimed then pending := true

(* publish() order: invalidate_apps_tool_refresh (generation
   wrapping_add 1 under the publication mutex) -> load
   current -> retain_ema = current.config.is_some() ->
   EMA context get_or_init only when xaa_enabled and some
   enabled EMA server -> gate pending -> retire shared
   connections when !reuse_previous -> auth match/owner/
   generation -> build connection set (boxed, outside the
   caller's nested future) -> hosted event server retained
   test -> event-stream cancellation lock, superseded weak
   list retain-live + push current, publication lock ->
   revoke retired EMA against the still-current runtime ->
   store new published runtime -> drop publication lock ->
   gate send(true) -> if event server not retained, cancel
   event streams + retained subscription. The catalog
   publication mutex is held only through synchronous
   publication, never network I/O or call drain. *)
let publish_steps =
  [ "invalidate_apps_tool_refresh"; "load_current";
    "maybe_init_ema"; "gate_pending";
    "retire_shared_if_not_reuse"; "auth_match_owner_generation";
    "build_connection_set"; "hosted_event_server_retained_test";
    "superseded_retain_and_push"; "revoke_retired_ema";
    "store_published"; "gate_open";
    "cancel_event_streams_if_not_retained" ]

(* auth_matches: both None true; one None false; both Some
   requires full equality plus account id, user id, fedramp
   flag and token equality (values never represented here).
   AuthOwner capture needs auth AND manager state; same_owner
   needs equal owner AND identical manager Arc, or (None,
   None) falling back to auth_matches. auth_generation Arc
   is reused iff auth_matches, else fresh -- bindings keyed
   by generation invalidate on any auth change. *)
let auth_matches ~previous_present ~latest_present ~all_fields_equal =
  match (previous_present, latest_present) with
  | false, false -> true
  | true, true -> all_fields_equal
  | _ -> false

let same_owner ~previous_owner ~next_owner ~same_manager ~auth_matches =
  match (previous_owner, next_owner) with
  | Some p, Some n -> p = n && same_manager
  | None, None -> auth_matches
  | _ -> false

let auth_generation_reused ~auth_matches = auth_matches

(* environments_match: config present, selections equal as
   slices, ready map same length and every ready env is
   Arc-identical to the published one. *)
let environments_match ~config_present ~selections_equal ~same_len
    ~all_ptr_eq =
  config_present && selections_equal && same_len && all_ptr_eq

(* Hosted-apps gate wording. *)
let ensure_host_owned_apps ~registered_host_owned server =
  if registered_host_owned then Ok ()
  else
    Error
      (Printf.sprintf
         "MCP server '%s' is not registered by the hosted runtime" server)

(* Binding cache: stable catalog revisions (required
   servers/plugins waited) + model must both match the
   cached entry and the weak binding must upgrade; only
   then cache_hit. Cached catalog descriptions survive
   between turns; only live callers retain execution
   handles. current_binding_with_requirements resolves
   required names against the captured runtime (unknown
   names dropped), chains required keys, records startup
   readiness "model_binding" before binding. *)
let binding_cache_hit ~revisions_stable ~revisions_equal ~model_equal
    ~weak_alive =
  revisions_stable && revisions_equal && model_equal && weak_alive

let startup_readiness_label = "model_binding"

(* Resource cache generation: fetch_add(1, AcqRel) on
   invalidate; cache key pairs server with the generation
   at lookup. EMA revoke/quiesce act only on an initialized
   Ok context; quiesce revokes then drains. empty runtime:
   no config/startup input, empty connection set with the
   prefix flag, fresh auth generation. *)
let resource_cache_generation_next g = g + 1

(* ============================================================ *)
(* 3. child_config.rs                                           *)
(* ============================================================ *)

let max_spawn_agent_model_overrides = 16
let default_role_name = "default"

type spawn_config_version = Spawn_v1 | Spawn_v2

(* model_supports_multi_agent_backend: non-v2 runtime
   accepts every model; v2 rejects only Disabled. *)
let model_supports_multi_agent_backend ~uses_v2_runtime
    ~model_version_is_disabled =
  (not uses_v2_runtime) || not model_version_is_disabled

(* prepare_agent_spawn_config order:
   1. build_agent_spawn_config (shared config + step model/
      effort/summary + base instructions/provenance);
   2. V1 + full-history fork rejects any agent_type;
   3. model/effort overrides applied;
   4. service-tier inheritance when not shared and no spawn
      tier override (parent thread preference, before role);
   5. role applied unless (full fork and not (V2 with role));
      V2 full fork + role + no developer instructions after
      role clones the turn's;
   6. requested tier filtered by expose_spawn_agent_service_
      tier; apply tier when shared or requested present;
   7. runtime overrides again (approval/reviewer/env ids/
      cwd/permission profile);
   8. role_name remembered: explicit, else V2 non-fork
      configured default role WITH config_file -> "default". *)
let prepare_spawn_steps =
  [ "build_spawn_config"; "v1_full_fork_role_reject";
    "model_effort_overrides"; "inherit_service_tier_if_unshared";
    "apply_role_unless_full_fork"; "apply_service_tier";
    "runtime_overrides"; "remember_role_name" ]

let reject_full_fork_agent_type_override ~version ~full_history_fork
    ~role_name =
  if version = Spawn_v1 && full_history_fork && role_name <> None then
    Error
      "Full-history forked agents inherit the parent agent type; omit \
       agent_type, or spawn without a full-history fork."
  else Ok ()

let role_applies ~version ~full_history_fork ~role_name =
  (not full_history_fork)
  || (version = Spawn_v2 && role_name <> None)

let remembered_role_name ~version ~full_history_fork ~role_name
    ~default_role_has_config_file =
  match role_name with
  | Some _ -> role_name
  | None ->
      if version = Spawn_v2 && (not full_history_fork)
         && default_role_has_config_file
      then Some default_role_name
      else None

(* build_agent_shared_config: clone turn config; spawn tier
   override replaces with its inherited tier; SubagentDefault
   ContextLimits clears context window + auto-compact limit;
   token_budget from configured (not resolved) budget;
   direct-only namespaces cloned when overridden; model/
   provider from turn; effort = turn effort or model
   default; developer instructions inherited (v2 subagent
   instructions win when set); runtime overrides.
   Resume config = shared with base instructions cleared
   (rollout/session metadata is the source). *)
let inherited_developer_instructions ~uses_v2 ~subagent_instructions
    ~turn_instructions =
  if uses_v2 then
    match subagent_instructions with
    | Some _ -> subagent_instructions
    | None -> turn_instructions
  else turn_instructions

let runtime_override_errors =
  [ "approval_policy is invalid: {err}";
    "permission_profile is invalid: {err}" ]

(* resolve_spawn_agent_model_overrides: requested model
   falls back to agent_default_subagent_model, effort to
   agent_default_subagent_reasoning_effort (config defaults
   apply even when the tool omitted both). Model present:
   offline model list, find among backend-eligible, cap
   list at 16 in the unknown-model error; effort validated
   against the SELECTED model; effort defaults to selected
   model's default. Effort only: validated against the step
   model, slug kept. Neither: None (config untouched). *)
let unknown_spawn_model_error ~requested ~available =
  Printf.sprintf "Unknown model `%s` for spawn_agent. Available models: %s"
    requested (String.concat ", " available)

let cap_available_models models =
  let rec take n = function
    | [] -> []
    | _ when n = 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  take max_spawn_agent_model_overrides models

(* apply_spawn_agent_service_tier: no requested tier first
   resolves the inherited tier through the host; no tier at
   all or the default request value returns Ok untouched;
   missing child model is an error; requested tier must be
   supported AND feature-enabled AND provider-allowed else
   the unavailable wording; inherited unsupported tier is
   silently cleared to None. *)
let service_tier_unavailable_error ~tier ~model =
  Printf.sprintf
    "Service tier `%s` is unavailable for model `%s`. Omit service_tier \
     to inherit the usual tier."
    tier model

let service_tier_missing_model_error =
  "spawn_agent could not resolve the child model for service tier \
   validation"

type tier_outcome = Tier_keep | Tier_clear | Tier_error of string

let service_tier_outcome ~requested ~is_default_value ~supported
    ~feature_enabled ~provider_allows ~tier ~model =
  if is_default_value then Tier_keep
  else if requested && (not (supported && feature_enabled && provider_allows))
  then Tier_error (service_tier_unavailable_error ~tier ~model)
  else if not supported then Tier_clear
  else Tier_keep

(* apply_spawn_agent_role: role first; effort revalidated
   only when model or effort actually changed and an effort
   is set; synthetic-origin models skip validation; missing
   model after a change is the validation wording. *)
let role_effort_revalidate ~model_changed ~effort_changed ~effort_set
    ~synthetic_origin =
  (model_changed || effort_changed) && effort_set && not synthetic_origin

let role_missing_model_error =
  "spawn_agent could not resolve the child model for reasoning effort \
   validation"

(* ============================================================ *)
(* 4. role.rs                                                   *)
(* ============================================================ *)

let agent_type_unavailable_error = "agent type is currently not available"

(* apply_role_to_config: name defaults to "default";
   configured roles shadow built-ins; unknown ->
   "unknown agent_type '{name}'" (not masked); inner
   failures are warn-logged and masked as the unavailable
   error. No config_file -> Ok no-op. *)
let unknown_agent_type_error name =
  Printf.sprintf "unknown agent_type '%s'" name

let resolve_role ~configured ~built_in =
  match configured with Some _ -> configured | None -> built_in

(* Bounded overrides: only developer_instructions, model,
   effort, summary, verbosity, personality, service_tier
   carry over; features only DISABLE the five capability
   features (shell_tool, apps, plugins, memory_tool,
   request_permissions_tool -- key spellings are feature-
   line owned); skills only retain disabled entries,
   disabled bundled, include_instructions=false, and clear
   max_context_tokens/catalog_layout; empty override layer
   is a no-op (config untouched, no session layer pushed).
   Roles may reduce capabilities, never replace parent
   authority. *)
let role_disableable_features =
  [ "ShellTool"; "Apps"; "Plugins"; "MemoryTool";
    "RequestPermissionsTool" ]

let role_feature_override ~feature ~enabled =
  (not enabled) && List.mem feature role_disableable_features

type skills_override_view = {
  disabled_skill_entries : int;
  bundled_disabled : bool;
  include_instructions_false : bool;
}

let skills_override_present s =
  s.disabled_skill_entries > 0 || s.bundled_disabled
  || s.include_instructions_false

(* build_next_config: session layer pushed first, then typed
   fields; service tier fast requires FastMode, flex always,
   "ultrafast" requires UltrafastMode, unknown tiers pass
   through verbatim; feature keys disabled; skills
   include_instructions=false clears include_skill_
   instructions; personality None transition either way
   with model-provenance base instructions clears base
   instructions + provenance (baked personality strip). *)
type role_tier_outcome = Role_tier_none | Role_tier_value of string

let role_service_tier ~tier ~fast_mode ~ultrafast_mode =
  match tier with
  | "fast" ->
      if fast_mode then Role_tier_value "fast" else Role_tier_none
  | "flex" -> Role_tier_value "flex"
  | "ultrafast" ->
      if ultrafast_mode then Role_tier_value "ultrafast"
      else Role_tier_none
  | other -> Role_tier_value other

let role_strips_baked_personality ~before_none ~after_none
    ~model_provenance =
  before_none <> after_none && model_provenance

(* load_role_layer_toml: built-in reads embedded contents
   with codex_home base; configured reads the sensitive
   file, base = parent dir (no parent -> "No corresponding
   config content"), parses agent-role file with the role
   name; both deserialize-validate then resolve relative
   paths against the base. *)
let no_role_config_content_error = "No corresponding config content"

(* Built-in roles: default (no file), explorer
   (explorer.toml), worker (no file). Awaiter is commented
   out upstream and does not resolve, though awaiter.toml
   contents remain embedded. *)
let built_in_roles =
  [ ("default", Some "Default agent.", None);
    ("explorer", None, Some "explorer.toml");
    ("worker", None, None) ]

let built_in_config_file_contents = function
  | "explorer.toml" -> Some "embedded:explorer.toml"
  | "awaiter.toml" -> Some "embedded:awaiter.toml"
  | _ -> None

(* spawn_tool_spec rendering: user roles first (BTreeMap
   order), then built-ins not shadowed; "Available roles:\n"
   + join "\n"; described role "{name}: {\n{desc}{locked}\n}",
   undescribed "{name}: no description"; locked note from
   the role file's model/effort (built-in contents or file
   read, parse failure = no note), four wordings. *)
let locked_settings_note ~model ~effort =
  match (model, effort) with
  | Some m, Some e ->
      Printf.sprintf
        "\n- This role's model is set to `%s` and its reasoning effort \
         is set to `%s`. These settings cannot be changed."
        m e
  | Some m, None ->
      Printf.sprintf
        "\n- This role's model is set to `%s` and cannot be changed." m
  | None, Some e ->
      Printf.sprintf
        "\n- This role's reasoning effort is set to `%s` and cannot be \
         changed."
        e
  | None, None -> ""

let format_role ~name ~description ~locked_note =
  match description with
  | Some desc -> Printf.sprintf "%s: {\n%s%s\n}" name desc locked_note
  | None -> Printf.sprintf "%s: no description" name

let render_available_roles formatted =
  "Available roles:\n" ^ String.concat "\n" formatted

(* ============================================================ *)
(* 5. history.rs fork sanitization                              *)
(* ============================================================ *)

type rollout_item_kind =
  | Item_response
  | Item_compacted
  | Item_world_state
  | Item_event of string
  | Item_other

(* keep gate: fork-prefix response items always pass the
   first gate; otherwise keep_forked_rollout_item (session
   line) decides; paginated mode additionally drops
   ItemCompleted/TokenCount/ThreadGoalUpdated/
   ThreadSettingsApplied events even inside the prefix. *)
let paginated_dropped_event = function
  | "ItemCompleted" | "TokenCount" | "ThreadGoalUpdated"
  | "ThreadSettingsApplied" ->
      true
  | _ -> false

let fork_item_passes_gate ~preserve_fork_prefix ~kind ~keep
    ~paginated =
  let first =
    (preserve_fork_prefix && kind = Item_response) || keep
  in
  let paginated_drop =
    paginated
    &&
    match kind with
    | Item_event name -> paginated_dropped_event name
    | _ -> false
  in
  first && not paginated_drop

(* Envelope retention: child_retention Some(false) drops;
   Some(true) is explicit. inherited_user_message set when
   prefix, explicit, or v2 user/assistant/developer message.
   sender_user_messages taken clears user_input_order, as
   does any non-user message. Final retain = prefix ||
   explicit || retain_response(envelope). *)
let envelope_retained ~child_retention ~preserve_fork_prefix
    ~retain_response =
  match child_retention with
  | Some false -> false
  | Some true -> true
  | None -> preserve_fork_prefix || retain_response

let envelope_mark_inherited ~preserve_fork_prefix ~explicitly_retained
    ~uses_v2 ~role =
  preserve_fork_prefix || explicitly_retained
  || (uses_v2 && List.mem role [ "user"; "assistant"; "developer" ])

let envelope_clear_user_input_order ~had_sender_user_messages ~role =
  had_sender_user_messages || role <> "user"

(* Compacted: latest_token_usage_record cleared; resume
   metadata version set to the fork version, turn
   attribution cleared, previous_turn_settings cleared
   unless baselines preserved; guardian_history cleared;
   retained_context reset to default only for v2 (None for
   v1); replacement_history envelopes sanitized in place.
   WorldState kept only for v2 or prefix, with
   "multi_agent_usage_hint" removed. Other kept kinds pass
   unchanged. *)
let compacted_retained_context_reset ~uses_v2 = uses_v2
let world_state_kept ~uses_v2 ~preserve_fork_prefix =
  uses_v2 || preserve_fork_prefix

let world_state_removed_key = "multi_agent_usage_hint"

(* sanitize_agent_fork_prefix: prefix_len clamped to len;
   extract_if over the prefix only, baselines preserved,
   paginated mode, retain_response always true; returns
   surviving prefix length. Items past the prefix are
   untouched. *)
let fork_prefix_survivors ~prefix_len ~total ~removed =
  min prefix_len total - removed

(* sanitize_referenced_agent_fork: no-op unless first item
   is SessionMeta with history_base, meta id == thread,
   forked_from_id present, no subagent_history_start_
   ordinal, session_id != thread id. Boundary = first
   ThreadSettingsApplied for this thread, else first
   Compacted whose dynamic-tools snapshot names this
   thread, else (base ends inside parent prefix) whole
   history; missing boundary is InvalidRequest wording.
   The ancestor prefix is then sanitized in place without
   changing referenced source history. *)
let referenced_fork_applies ~has_history_base ~id_matches
    ~has_forked_from ~has_start_ordinal ~session_is_thread =
  has_history_base && id_matches && has_forked_from
  && (not has_start_ordinal) && not session_is_thread

let referenced_fork_boundary_error =
  "referenced agent fork history is missing its child boundary"

(* ============================================================ *)
(* 6. Precision edges                                           *)
(* ============================================================ *)

(* Equal precedence: stable sort keeps registration order,
   last action wins the key; conflict contenders list in
   sorted-action order. Plugin order 0 beats order 1
   (Reverse); extension order 1 beats order 0. *)
let plugin_order_wins a b = compare_precedence (Prec_plugin a)
                              (Prec_plugin b) > 0

let extension_order_wins a b =
  compare_precedence (Prec_extension a) (Prec_extension b) > 0

(* Disabled persistence happens during the winner sweep in
   key order, so a disabled winner can veto a same-name
   scoped winner processed later; host-owned Apps escape
   the requirements denial but not the plain name veto
   (disabled_server_names applies before the Apps check). *)
let apps_escape_requirements_not_name_veto = true

(* EMA: enabled &= allowed -- an already-disabled EMA
   server stays disabled with its original reason; EMA
   denial itself never writes disabled_reason. *)
let ema_denial_writes_reason = false

let _ = Rmcp.default_startup_timeout_secs
let _ = Control.agent_status_is_final Control.Running
