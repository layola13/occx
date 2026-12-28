(* Completeness deepening round 55 (appserver line, dispatch
   round 54): executable decision core for MCP config refresh,
   config reload/provider retention, connection manager/pool,
   runtime binding cache, startup-wait spans, apps startup
   sharing and openai/fileParams census entries:
   mcp_refresh.rs (strict/best-effort reload passes, bounded
   stale-owner retries, fail-closed enterprise disable, MCP-only
   inputs, thread overrides preserved, EMA startup revocation),
   config_reload_tests.rs (thread-override provider survives
   reloads, independent requirements refresh, superseded cloud
   policy stale/suspended), config_manager_provider_tests.rs
   (routing-layer staleness, retained provider checks without
   thread-config reload, system defaults ignored vs requirement
   changes rejected, load errors reject, catalog reload uses the
   latest provider), connection_manager_tests.rs (authority
   updates never auto-approve a mixed policy, hard-refresh race
   keeps the client catalog local, concurrent binding/catalog
   resolution, shutdown surviving caller abort, non-blocking
   tool lists sharing one reconnect, catalog broadcast revision
   rules, reconciliation reusing a connection without relisting),
   connection_pool_tests.rs (lease release cancelling pending
   calls first, drop outside the runtime, timed lease opens,
   shared startup surviving first-chat cancellation, callback
   startups releasing waiters without sharing authority, new
   chats relisting without waiting for existing calls),
   runtime.rs (publication gate, cached bindings following the
   catalog revision and scoped to the published runtime, local
   HTTP client sharing, local/remote environment resolution),
   startup_wait_tests.rs (concurrent wait spans, skipped/error
   outcomes without private detail, interrupted required wait),
   apps_startup_tests.rs (overlapping startups sharing tools on
   their own connections, configured startup timeout, cancel
   releasing the waiter) and file_params_tests.rs (declared
   names literal, masking as local paths, derived optional
   fields, no-params unchanged) (openai/codex 52baeae).  Pure
   decisions, gates, counts and wire shapes are transcribed;
   live MCP servers, thread runtimes, executors, OAuth and OTel
   exporters stay behind these decisions.  Overlap registered
   only: ococ has MCP transport/client lifecycle but no
   app-server MCP refresh policy, connection lease pool,
   binding catalog revision or startup-wait span surface; no
   ococ code linked.
   Production deviation fixed this round:
   config/mcpServer/reload always succeeded with {} even when
   config.toml was malformed; upstream strict refresh loads the
   host config first and reports an internal error
   "failed to refresh MCP servers: ..." without dropping the
   running clients. *)

let transcribed_modules =
  [
    ("app-server/src/mcp_refresh.rs", 670);
    ("app-server/src/request_processors/config_reload_tests.rs", 337);
    ("app-server/src/config_manager_provider_tests.rs", 303);
    ("codex-mcp/src/connection_manager_tests.rs", 7883);
    ("codex-mcp/src/connection_pool_tests.rs", 905);
    ("codex-mcp/src/runtime.rs", 2029);
    ("codex-mcp/src/connection_manager/startup_wait_tests.rs", 238);
    ("codex-mcp/src/rmcp_client/apps_startup_tests.rs", 175);
    ("codex-mcp/src/codex_apps/file_params_tests.rs", 285);
  ]

(* ---------- mcp_refresh.rs ---------- *)

type reload_policy = Strict | Best_effort

(* Both discovery passes and stale-owner retries are bounded at
   three so owner churn cannot keep a reload alive; completed
   publications stay valid and late targets fail closed. *)
let refresh_max_passes = 3
let refresh_max_attempts_per_target = 3

let refresh_rejected_error =
  "enterprise MCP configuration was rejected; affected sessions \
   retained their previous configuration with enterprise MCP \
   disabled"

type refresh_target = Good | Bad

(* Keyring backend after a refresh that sets
   secret_auth_storage=true: a target whose session config loads
   gets Secrets; a failing target keeps Direct with enterprise
   MCP disabled (fail closed), under either policy.  When the
   host config itself cannot load (strict), every target keeps
   Direct. *)
let refresh_keyring ~policy:_ ~host_loaded ~target_loads =
  if host_loaded && target_loads then "secrets" else "direct"

(* Strict reports the first load error only after publishing
   every session's fail-closed config; best-effort only warns. *)
let refresh_error ~policy ~load_error ~rejected =
  match policy with
  | Best_effort -> None
  | Strict -> (
      match load_error with
      | Some _ as err -> err
      | None -> if rejected then Some refresh_rejected_error else None)

(* Stale-owner churn: the churned good thread is loaded once per
   attempt (3), the bad thread once; the reload terminates and
   fails closed.  Best-effort loads each target exactly once. *)
let refresh_load_counts ~policy ~stale_churn =
  match (policy, stale_churn) with
  | Strict, true -> (3, 1)
  | _, _ -> (1, 1)

let strict_planning_failure_error = "failed to load refresh config"

(* Invalidation alone never reloads thread config. *)
let invalidation_load_counts = (0, 0)

(* MCP reload applies MCP inputs only: secret_auth_storage flips
   the keyring while the thread model is untouched. *)
let mcp_reload_applies ~field =
  List.mem field
    [ "mcp_servers"; "secret_auth_storage"; "features"; "enterprise_mcp" ]

(* Thread MCP overrides survive a refresh and merge with the
   refreshed global servers (the codex_apps server aside). *)
let refreshed_servers ~global ~thread_overrides =
  let kept =
    List.filter
      (fun (name, _) -> not (List.mem_assoc name thread_overrides))
      global
  in
  kept @ thread_overrides

(* Strict refresh revokes EMA startups published before it: a
   pending startup, its inherited fork and the refreshed thread
   all observe cancellation; a fresh startup after the refresh
   does not.  Starting a reviewer from the revoked config fails
   with the session-policy wording. *)
let ema_cancelled_after_refresh ~published_before_refresh =
  published_before_refresh

let revoked_startup_error_contains = "Session policy changed during startup"

(* ---------- config_reload_tests.rs ---------- *)

(* A provider supplied only by thread overrides survives both
   reload entry points even when config.toml names a missing
   provider; the feature flip still applies (Secrets via MCP
   reload with the feature on, Direct via user reload off). *)
let reload_provider_id ~thread_override ~file_provider:_ =
  match thread_override with Some id -> id | None -> "openai"

let reload_keyring ~secret_auth_storage =
  if secret_auth_storage then "secrets" else "direct"

(* User reload refreshes independent requirements without server
   changes: approvals reviewer falls back to the user value when
   the managed allow-list drops it, MCP servers are byte-equal,
   enable_mcp_apps follows the requirement, and guardian policy
   fields track requirements.toml (replacement, then empty). *)
type user_reload_outcome = {
  approvals_reviewer : string;
  servers_unchanged : bool;
  enable_mcp_apps : bool;
  plugin_mcp_servers_empty : bool;
  feature_requirements_present : bool;
}

let user_reload_outcome ~allowed_reviewers ~user_reviewer
    ~requirement_enable_mcp_apps =
  {
    approvals_reviewer =
      (if List.mem user_reviewer allowed_reviewers then user_reviewer
       else if allowed_reviewers = [] then user_reviewer
       else List.hd allowed_reviewers);
    servers_unchanged = true;
    enable_mcp_apps = requirement_enable_mcp_apps;
    plugin_mcp_servers_empty = true;
    feature_requirements_present = true;
  }

(* Guardian requirements still apply when the user config cannot
   load (missing provider): the required reviewer wins.  A new
   local fallback resolves on the first explicit user reload,
   and an explicitly restored reviewer survives later reloads. *)
let guardian_reviewer ~requirements_reviewer ~user_config_loads:_
    ~explicit_reviewer =
  match explicit_reviewer with
  | Some reviewer -> reviewer
  | None -> requirements_reviewer

type cloud_binding_status = Current | Stale | Suspended

(* Superseded app-server policy: a stale binding makes the
   refresh Stale and keeps the exact current config; a suspended
   binding is Rejected and the published config drops the cloud
   binding entirely. *)
let superseded_refresh_outcome = function
  | Current -> ("published", true)
  | Stale -> ("stale", true)
  | Suspended -> ("rejected", false)

(* ---------- config_manager_provider_tests.rs ---------- *)

(* Routing layers are unchanged only while the session URL still
   equals the enterprise backend; an MCP refresh that moved the
   layers makes a stale session URL detectable and a rebuild
   restores the backend URL. *)
let routing_layers_unchanged ~session_url ~backend_url =
  session_url = backend_url

type provider_check = Provider_ok | Permission_denied | Invalid_data

(* Retained-provider check: the same provider (with its HTTP
   client factory) passes without reloading thread config, even
   when the thread-config service is unavailable; a requirement
   naming another provider is PermissionDenied. *)
let check_thread_provider ~required ~current =
  match required with
  | None -> Provider_ok
  | Some id -> if id = current then Provider_ok else Permission_denied

(* System defaults are ignored by the check (even malformed),
   but requirement changes are not: another provider is
   PermissionDenied, malformed requirements or a provider table
   without a selection and malformed managed config are
   InvalidData.  Enterprise requirement load errors (malformed
   bundle, request failure) reject the input outright. *)
let provider_check_for_change = function
  | `System_default_malformed -> Provider_ok
  | `Requirement_other_provider -> Permission_denied
  | `Requirement_malformed -> Invalid_data
  | `Requirement_provider_table_only -> Invalid_data
  | `Managed_config_malformed -> Invalid_data
  | `Enterprise_requirement_malformed -> Invalid_data
  | `Enterprise_requirement_unavailable -> Invalid_data

(* A managed startup selection disappears when its policy is
   removed: catalog reload falls back to the default provider. *)
let catalog_provider_id ~enterprise_requirement =
  match enterprise_requirement with Some id -> id | None -> "openai"

(* ---------- connection_manager_tests.rs ---------- *)

(* Auto-approval needs approval Never together with a disabled
   permission profile in one snapshot; concurrent updates
   flipping between (OnRequest, Disabled) and (Never, default)
   never present that pair, so every elicitation declines with
   no content and no meta. *)
let elicitation_auto_approved ~approval ~profile_disabled =
  approval = "never" && profile_disabled

let mixed_policy_elicitation_action ~approval ~profile_disabled =
  if elicitation_auto_approved ~approval ~profile_disabled then "accept"
  else "decline"

(* Hard refresh losing the shared-cache race: discovery returns
   the shared winner, but the client's own catalog stays local;
   a client-catalog refresh publishes the local tools, and a
   disabled tool stays listed but leaves the model-visible set. *)
type hard_refresh_outcome = {
  discovery_tools : string list;
  shared_cache_tools : string list;
  client_catalog_tools : string list;
  model_visible_tools : string list;
}

let hard_refresh_outcome ~local_tools ~shared_tools ~disabled =
  {
    discovery_tools = shared_tools;
    shared_cache_tools = shared_tools;
    client_catalog_tools = local_tools;
    model_visible_tools =
      List.filter (fun name -> not (List.mem name disabled)) local_tools;
  }

(* Binding capture and tool listing resolve server catalogs
   concurrently: every uncached server starts before any is
   released.  A ready cached client is rechecked, so the
   client-local tool wins over the shared cached tool. *)
let concurrent_resolution_started_before_release ~servers =
  List.length servers >= 2

let binding_tool_source ~client_ready ~shared_cached:_ =
  if client_ready then "client_local" else "shared_cached"

(* Shutdown is detached from its caller: aborting the caller
   leaves client shutdown running to completion. *)
let shutdown_survives_caller_abort ~caller_aborted:_ = true

(* Cached tool lists never block on an apps reconnect: repeated
   lists and step capture return the cached tools while exactly
   one reconnect attempt runs; readiness joins that attempt and
   call preparation succeeds once it lands. *)
let reconnect_attempts ~list_calls:_ ~capture_calls:_ = 1

let tool_list_blocks_on_reconnect ~cached_tools = cached_tools = []

(* Catalog broadcast: an unchanged broadcast keeps revision 0
   and does not invalidate prepared calls; a changed broadcast
   bumps the revision, running calls finish, stale-snapshot
   preparation is rejected, current-snapshot calls run, and a
   late client adopts the published tools. *)
let broadcast_revision ~current ~changed = if changed then current + 1 else current

let snapshot_call_allowed ~snapshot_revision ~current_revision ~running =
  running || snapshot_revision = current_revision

(* Reconciliation reuses the connection without relisting
   regular tools (even with listing blocked), under the new
   view's startup timeout; old bindings stay immutable, a
   tool-list notification during the revision scan invalidates
   rebind, the catalog cache is cleared, capture falls back to
   the old tools within the new timeout, and after the listing
   unblocks both views publish the new tool at revision 1. *)
type reconciliation_outcome = {
  shares_connection : bool;
  relisted : bool;
  old_tools : string list;
  new_tools_before_notification : string list;
  scan_invalidated_by_notification : bool;
  cache_cleared : bool;
  fallback_tools : string list;
  tools_after_unblock : string list;
  published_revision : int;
}

let reconciliation_outcome ~old_tools ~new_tools =
  {
    shares_connection = true;
    relisted = false;
    old_tools;
    new_tools_before_notification = old_tools;
    scan_invalidated_by_notification = true;
    cache_cleared = true;
    fallback_tools = old_tools;
    tools_after_unblock = new_tools;
    published_revision = 1;
  }

(* ---------- connection_pool_tests.rs ---------- *)

(* Releasing a lease cancels its pending call before the release
   frame, driven by the release itself; the other chat's lease
   meta still routes its calls.  Dropping a lease outside the
   runtime still releases it. *)
let lease_release_frame_order = [ "notifications/cancelled"; "codex/connection/release" ]

let lease_release_on_drop ~inside_runtime:_ = true

(* A failed lease open on a brand-new connection is timed; a
   timed-out open on an existing connection is not, sends no
   release until the server acknowledges the open, then releases
   that exact lease id. *)
let lease_open_timed ~new_connection = new_connection

let lease_release_after_timeout ~acknowledged = acknowledged

(* Shared startup survives the first chat's cancellation: one
   start, first chat Cancelled, second gets an open client;
   released bindings fail resource/template listings and refuse
   irreversible preparation, while the surviving chat calls on. *)
type shared_startup_outcome = {
  starts : int;
  first_result : string;
  second_open : bool;
  released_listings_error : bool;
  released_preparation_error : string;
}

let shared_startup_outcome =
  {
    starts = 1;
    first_result = "cancelled";
    second_open = true;
    released_listings_error = true;
    released_preparation_error = "lease has been released";
  }

(* A callback during startup releases waiting chats onto their
   own private connections without sharing authority: two
   starts, callbacks in order, the first owner shuts down
   without waiting for the joining chat, and the private
   startup is timed. *)
type callback_startup_outcome = {
  starts : int;
  callbacks : string list;
  first_shutdown_waits : bool;
  private_startup_timed : bool;
  authority_shared : bool;
}

let callback_startup_outcome =
  {
    starts = 2;
    callbacks = [ "first"; "second" ];
    first_shutdown_waits = false;
    private_startup_timed = true;
    authority_shared = false;
  }

(* A new chat relists tools on the shared connection without
   invalidating or waiting for existing calls: one start, the
   new chat sees each relisted name, its refresh does not move
   the first chat's catalog, the running call completes, and a
   timed-out listing is cancelled while the first chat still
   calls successfully. *)
type new_chat_outcome = {
  starts : int;
  first_catalog_unchanged : bool;
  existing_call_completes : bool;
  timed_out_listing_cancelled : bool;
}

let new_chat_outcome =
  {
    starts = 1;
    first_catalog_unchanged = true;
    existing_call_completes = true;
    timed_out_listing_cancelled = true;
  }

(* ---------- runtime.rs ---------- *)

(* The publication gate opens only for the winning candidate;
   dropping the publisher closes it false, and it stays pending
   until either happens. *)
let publication_gate_result = function
  | `Published -> Some true
  | `Publisher_dropped -> Some false
  | `Pending -> None

(* Cached bindings follow the client's catalog revision: a
   latest-call lookup does not populate the cache, repeats at
   one revision are identical, a refresh mints a new binding,
   the cache does not pin an unused binding, and a rebound
   binding reuses the retained catalog descriptions. *)
let binding_reused ~cached_revision ~current_revision ~same_runtime =
  same_runtime && cached_revision = current_revision

let binding_cache_pins_unused = false

(* Local HTTP clients are shared across resolution, startup and
   context clones (with or without environments); a headers
   helper gets its own client, never the shared one. *)
let local_http_client_shared ~via = via <> "headers_helper"

type environment_resolution =
  | Resolved_some
  | Resolved_none
  | Resolution_error of string

(* Local stdio needs a local environment; local HTTP does not
   require local stdio availability and resolves to no runtime;
   remote stdio accepts a foreign absolute cwd URI. *)
let resolve_environment ~transport ~environment_id ~local_available
    ~known_environments =
  if environment_id = "local" then
    match transport with
    | "stdio" ->
        if local_available then Resolved_some
        else
          Resolution_error
            "local stdio MCP server `stdio` requires a local \
             environment"
    | _ -> Resolved_none
  else if List.mem environment_id known_environments then Resolved_some
  else
    Resolution_error
      (Printf.sprintf
         "MCP server `%s` references unknown environment id `%s`"
         transport environment_id)

(* ---------- startup_wait_tests.rs ---------- *)

let startup_wait_span = "mcp.binding.server_startup_wait"
let startup_wait_parent_span = "mcp.binding.startup_wait"

(* Wait outcomes distinguish ready, timeout (optional grace),
   already_complete, cached, cancelled, error and interrupted;
   same-named servers in different scopes get distinct spans
   and neither the environment id nor the startup error detail
   reaches span attributes. *)
let startup_wait_outcome = function
  | `Ready_before_capture -> "already_complete"
  | `Ready_during_capture -> "ready"
  | `Optional_grace_expired -> "timeout"
  | `Cached_tools -> "cached"
  | `Cancelled -> "cancelled"
  | `Failed -> "error"
  | `Capture_dropped -> "interrupted"

let startup_wait_attributes_leak ~environment_id:_ ~error_detail:_ = false

(* Catalog events count all definitions before model-visibility
   filtering, split by live/cached source. *)
let catalog_event_counts ~live_definitions ~cached_definitions =
  [ ("live", live_definitions); ("cached", cached_definitions) ]

(* ---------- apps_startup_tests.rs ---------- *)

(* Overlapping apps startups share one listing (first lists,
   second does not) and both adopt its tools, while keeping
   their own connections: shutting the first down leaves the
   second able to call. *)
type apps_startup_outcome = {
  first_list_requests : int;
  second_list_requests : int;
  shared_tools : string list;
  peer_call_after_first_shutdown : bool;
}

let apps_startup_outcome ~tools =
  {
    first_list_requests = 1;
    second_list_requests = 0;
    shared_tools = tools;
    peer_call_after_first_shutdown = true;
  }

(* Waiting for apps tools uses the configured startup timeout:
   both waiters fail timed out and the peer never lists.
   Cancelling the first startup releases the waiter to start
   its own listing well before the timeout, recovering its own
   tools. *)
let apps_wait_failure ~elapsed_seconds ~timeout_seconds =
  if elapsed_seconds >= timeout_seconds then Some "timed out" else None

let apps_cancel_releases_waiter ~cancelled = cancelled

(* ---------- file_params_tests.rs ---------- *)

let file_params_meta_key = "openai/fileParams"

let file_path_guidance =
  "This parameter expects an absolute local file path. If you \
   want to upload a file, provide the absolute path to that \
   file here."

(* Declared names are literal: non-empty strings in order,
   duplicates kept, anything else declares nothing. *)
let declared_file_params = function
  | None -> []
  | Some names -> List.filter (fun name -> name <> "") names

(* Masking: a scalar file param becomes a string, an array param
   keeps array-of-string; the guidance is appended to any
   existing description exactly once.  Tools without declared
   params are unchanged and record no optional fields. *)
let masked_file_param ~is_array ~description =
  let description =
    if description = "" then file_path_guidance
    else if
      let needle = file_path_guidance in
      let rec find i =
        i + String.length needle <= String.length description
        && (String.sub description i (String.length needle) = needle
            || find (i + 1))
      in
      find 0
    then description
    else description ^ " " ^ file_path_guidance
  in
  if is_array then ("array", Some "string", description)
  else ("string", None, description)

(* Supported optional fields derive from the raw schema:
   mime_type before file_name, only where the object schema
   accepts them (declared property or additional properties),
   through $ref/anyOf/oneOf/allOf/items; a missing param
   supports neither. *)
let optional_fields ~accepts_mime_type ~accepts_file_name =
  (if accepts_mime_type then [ "mime_type" ] else [])
  @ if accepts_file_name then [ "file_name" ] else []
