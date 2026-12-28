(* Completeness deepening round 23 (appserver line): executable
   effective-servers / trusted-access / daemon-settings
   semantics for codex-mcp/src/mcp/mod.rs, trusted_access.rs and
   app-server-daemon/src/settings.rs (openai/codex 52baeae), the
   9 mod_tests.rs + 5 trusted_access_tests.rs + 4
   settings_tests.rs census entries that stayed Blocked on live
   runtime/auth/filesystem backends: Apps originator/product-sku
   headers, executor credential policy and runtime servers
   preserved by effective_mcp_servers (reserved Apps name stays
   auth-gated), EMA catalog eligibility without widening policy,
   EMA auth statuses not waiting for account refresh, tool
   plugin context collection and selected-plugin attribution not
   joining an unrelated local summary, account-bound verified
   access delivery from the checked auth snapshot with identity
   changes rejected before/in flight and initial unsupported
   auth rejected after a switch, and daemon settings
   load/save/telemetry (unknown keys preserved, shutdown grace
   0..=300, update interval positive, presence vs default).
   No credential value is transcribed: auth is an identity
   snapshot (mode/account/fedramp/workspace) only.  Live
   connections/OAuth/filesystem stay pending per COVERAGE.md.
   ococ overlap registered only. *)

let transcribed_modules =
  [
    ("codex-mcp/src/mcp/mod.rs", 965);
    ("codex-mcp/src/mcp/mod_tests.rs", 937);
    ("codex-mcp/src/trusted_access.rs", 328);
    ("codex-mcp/src/trusted_access_tests.rs", 658);
    ("app-server-daemon/src/settings.rs", 242);
    ("app-server-daemon/src/settings_tests.rs", 155);
  ]

(* ---------- Apps server config headers ---------- *)

let default_product_sku = "codex"

(* codex_apps_mcp_server_config transport headers: product sku
   always present (configured value or "codex"), originator
   forwarded only when set, env_http_headers always None. *)
let apps_server_headers ~product_sku ~originator =
  let sku = Option.value product_sku ~default:default_product_sku in
  let headers = [ ("X-OpenAI-Product-Sku", sku) ] in
  let headers =
    match originator with
    | Some originator -> headers @ [ ("originator", originator) ]
    | None -> headers
  in
  (List.sort (fun (a, _) (b, _) -> String.compare a b) headers, None)

(* ---------- effective servers ---------- *)

type credential_policy = Executor_only | Host_fallback_allowed

type effective_server = {
  key_environment : string option;
  name : string;
  url : string;
  enabled : bool;
  credential_policy : credential_policy;
  ema_eligible : bool;
  oauth_idp : string option;
}

let codex_apps_server_name = "codex_apps"

(* effective_mcp_servers preserves runtime/configured servers and
   each registration's credential policy; the reserved Apps name
   stays auth-gated even when a plugin supplied it, so without
   auth it disappears entirely. *)
let effective_servers ~auth_present servers =
  List.filter
    (fun server -> server.name <> codex_apps_server_name || auth_present)
    servers

(* EMA catalog eligibility: only configured servers, only when
   EMA (xaa) is enabled, and environment denial still disables
   without widening policy; oauth idp is attached exactly for
   eligible servers, auth stays ema_auth for all. *)
let ema_effective ~xaa_enabled ~denied ~idp entries =
  List.map
    (fun (name, configured) ->
      let eligible = configured && xaa_enabled in
      ( name,
        eligible && not denied,
        if eligible then Some idp else None ))
    entries

(* EMA auth statuses resolve from the cached snapshot as
   BearerToken without waiting for the held account-refresh
   lease. *)
type auth_state = Bearer_token | Other_state

let ema_auth_statuses names =
  List.map (fun name -> (name, Bearer_token)) names

(* ---------- tool plugin context ---------- *)

type plugin_summary = {
  config_name : string;
  display_name : string;
  app_connector_ids : string list;
  mcp_server_names : string list;
}

type catalog_plugin_server = {
  key : string;
  server_name : string;
  plugin_id : string;
  display_name : string;
  selected : bool;
}

type tool_plugin_context = {
  display_names_by_connector : (string * string list) list;
  display_names_by_server : (string * string list) list;
  plugin_ids_by_server : (string * string) list;
  selected_plugin_server_keys : string list;
}

let append_unique assoc key value =
  match List.assoc_opt key assoc with
  | None -> assoc @ [ (key, [ value ]) ]
  | Some values ->
      if List.mem value values then assoc
      else
        List.map
          (fun (candidate, existing) ->
            if candidate = key then (candidate, existing @ [ value ])
            else (candidate, existing))
          assoc

(* tool_plugin_context collects connector display names from
   capability summaries and server attribution from the catalog.
   A selected-plugin server does not join an unrelated local
   summary sharing its plugin id: connector names stay empty and
   only the selected attribution is recorded. *)
let tool_plugin_context ~summaries ~catalog_servers =
  let selected_ids =
    List.filter_map
      (fun server -> if server.selected then Some server.plugin_id else None)
      catalog_servers
  in
  let display_names_by_connector =
    List.fold_left
      (fun acc summary ->
        if List.mem summary.config_name selected_ids then acc
        else
          List.fold_left
            (fun acc connector_id ->
              append_unique acc connector_id summary.display_name)
            acc summary.app_connector_ids)
      [] summaries
  in
  {
    display_names_by_connector;
    display_names_by_server =
      List.map
        (fun server -> (server.key, [ server.display_name ]))
        catalog_servers;
    plugin_ids_by_server =
      List.map (fun server -> (server.key, server.plugin_id)) catalog_servers;
    selected_plugin_server_keys =
      List.filter_map
        (fun server -> if server.selected then Some server.key else None)
        catalog_servers;
  }

let plugin_id_for_server context key =
  List.assoc_opt key context.plugin_ids_by_server

(* ---------- trusted access identity snapshot ---------- *)

type auth_identity = {
  mode : string;
  account_id : string option;
  fedramp : bool;
  workspace : bool;
}

let chatgpt_identity account_id =
  {
    mode = "chatgpt";
    account_id = Some account_id;
    fedramp = false;
    workspace = false;
  }

let identity_supported identity =
  identity.mode = "chatgpt"
  &&
  match identity.account_id with
  | Some account_id -> String.trim account_id <> ""
  | None -> false

type verified_access = {
  status : string;
  grants : (string * string) list;
}

let unknown_access = { status = "unknown"; grants = [] }

let verified_access_url base_url =
  let base =
    if
      String.length base_url > 0
      && base_url.[String.length base_url - 1] = '/'
    then String.sub base_url 0 (String.length base_url - 1)
    else base_url
  in
  base ^ "/backend-api/accounts/verified_access"

let verified_access_timeout_ms = 2500
let verified_access_request_id = "trusted-access-status"

(* Request shape built from the checked snapshot: GET, account
   header from the snapshot, fedramp header only for fedramp
   accounts, 2.5s timeout, redirect stop, streamed response.
   Header values other than the account id are not modelled. *)
type verified_request = {
  method_ : string;
  url : string;
  header_names : string list;
  account_header : string option;
  timeout_ms : int;
  redirect_policy : string;
  request_id : string;
  stream_response : bool;
}

let build_verified_request ~base_url identity =
  {
    method_ = "GET";
    url = verified_access_url base_url;
    header_names =
      "authorization" :: "chatgpt-account-id"
      :: (if identity.fedramp then [ "x-openai-fedramp" ] else []);
    account_header = identity.account_id;
    timeout_ms = verified_access_timeout_ms;
    redirect_policy = "stop";
    request_id = verified_access_request_id;
    stream_response = true;
  }

(* add_context decision fold.  The initial identity must itself
   be supported (switching to ChatGPT afterwards does not help),
   the selected identity at send time must equal it (account,
   fedramp and workspace all count), headers come from the
   checked snapshot even if a later refresh differs, and an
   identity change while the request is in flight discards the
   response as unknown.  Grants map individual->user and
   organization->current_account; caller metadata is retained
   and any forged entitlement context is replaced. *)
let map_grant_source = function
  | "individual" -> "user"
  | "organization" -> "current_account"
  | other -> other

let add_verified_context ~initial ~selected_at_send ~selected_after
    ~response ~caller_meta =
  let access =
    if not (identity_supported initial) then unknown_access
    else if selected_at_send <> Some initial then unknown_access
    else if selected_after <> Some initial then unknown_access
    else
      {
        response with
        grants =
          List.map
            (fun (level, source) -> (level, map_grant_source source))
            response.grants;
      }
  in
  let request_sent =
    identity_supported initial && selected_at_send = Some initial
  in
  let entitlement =
    Codex_json.Object
      [
        ("status", Codex_json.String access.status);
        ( "grants",
          Codex_json.Array
            (List.map
               (fun (level, source) ->
                 Codex_json.Object
                   [
                     ("level", Codex_json.String level);
                     ("source", Codex_json.String source);
                   ])
               access.grants) );
      ]
  in
  let retained =
    List.filter
      (fun (key, _) -> key <> "openai/entitlementContext")
      caller_meta
  in
  (request_sent, retained @ [ ("openai/entitlementContext", entitlement) ])

(* ---------- daemon settings ---------- *)

let default_update_interval_minutes = 60
let default_shutdown_grace_seconds = 60
let max_shutdown_grace_seconds = 5 * 60

type daemon_settings = {
  remote_control_enabled : bool;
  feature_overrides : (string * bool) list;
  auto_update_enabled : bool;
  update_interval_minutes : int;
  shutdown_grace_seconds : int;
}

let default_settings =
  {
    remote_control_enabled = false;
    feature_overrides = [];
    auto_update_enabled = true;
    update_interval_minutes = default_update_interval_minutes;
    shutdown_grace_seconds = default_shutdown_grace_seconds;
  }

let validate_shutdown_grace seconds =
  if seconds <= max_shutdown_grace_seconds then Ok ()
  else
    Error
      (Printf.sprintf
         "shutdown grace must be between 0 and %d seconds"
         max_shutdown_grace_seconds)

let validate_update_interval minutes =
  if minutes > 0 then Ok () else Error "update interval must be positive"

let int_field fields key =
  match List.assoc_opt key fields with
  | Some (Codex_json.Number text) -> (
      match int_of_string_opt text with
      | Some value -> Ok (Some value)
      | None -> Error ("invalid integer for " ^ key))
  | Some _ -> Error ("invalid type for " ^ key)
  | None -> Ok None

let bool_field fields key default =
  match List.assoc_opt key fields with
  | Some (Codex_json.Bool value) -> Ok value
  | Some _ -> Error ("invalid type for " ^ key)
  | None -> Ok default

(* StoredSettings decode: legacy files with only
   remoteControlEnabled load with defaults; unknown keys are
   ignored on load and preserved on save (below). *)
let settings_of_json json =
  match json with
  | Codex_json.Object fields -> (
      let updater_fields =
        match List.assoc_opt "updater" fields with
        | Some (Codex_json.Object updater) -> updater
        | _ -> []
      in
      match
        ( bool_field fields "remoteControlEnabled" false,
          int_field fields "shutdownGraceSeconds",
          bool_field updater_fields "autoUpdateEnabled" true,
          int_field updater_fields "updateIntervalMinutes" )
      with
      | Ok remote, Ok grace, Ok auto_update, Ok interval ->
          let shutdown_grace_seconds =
            Option.value grace ~default:default_shutdown_grace_seconds
          in
          let update_interval_minutes =
            Option.value interval ~default:default_update_interval_minutes
          in
          let feature_overrides =
            match List.assoc_opt "featureOverrides" fields with
            | Some (Codex_json.Object overrides) ->
                List.filter_map
                  (fun (key, value) ->
                    match value with
                    | Codex_json.Bool flag -> Some (key, flag)
                    | _ -> None)
                  overrides
            | _ -> []
          in
          (match validate_update_interval update_interval_minutes with
           | Error _ as error -> error
           | Ok () -> (
               match validate_shutdown_grace shutdown_grace_seconds with
               | Error _ as error -> error
               | Ok () ->
                   Ok
                     {
                       remote_control_enabled = remote;
                       feature_overrides;
                       auto_update_enabled = auto_update;
                       update_interval_minutes;
                       shutdown_grace_seconds;
                     }))
      | Error message, _, _, _
      | _, Error message, _, _
      | _, _, Error message, _
      | _, _, _, Error message ->
          Error message)
  | _ -> Error "settings must be a JSON object"

let load_settings contents =
  match contents with
  | None -> Ok default_settings
  | Some json -> settings_of_json json

(* load_for_stop never fails: unreadable/invalid/out-of-range
   grace falls back to the 60s default, other fields default. *)
let load_for_stop contents =
  let grace =
    match contents with
    | Some (Codex_json.Object fields) -> (
        match int_field fields "shutdownGraceSeconds" with
        | Ok (Some seconds) when seconds <= max_shutdown_grace_seconds ->
            seconds
        | _ -> default_shutdown_grace_seconds)
    | _ -> default_shutdown_grace_seconds
  in
  { default_settings with shutdown_grace_seconds = grace }

(* save merges into the existing document: remoteControlEnabled
   and featureOverrides are rewritten (empty overrides remove
   the key), updater/shutdown/unknown future keys survive. *)
let save_settings existing settings =
  let fields =
    match existing with
    | Some (Codex_json.Object fields) -> fields
    | _ -> []
  in
  let replace key value fields =
    if List.mem_assoc key fields then
      List.map
        (fun (candidate, existing) ->
          if candidate = key then (candidate, value) else (candidate, existing))
        fields
    else fields @ [ (key, value) ]
  in
  let fields =
    replace "remoteControlEnabled"
      (Codex_json.Bool settings.remote_control_enabled)
      fields
  in
  let fields =
    if settings.feature_overrides = [] then
      List.remove_assoc "featureOverrides" fields
    else
      replace "featureOverrides"
        (Codex_json.Object
           (List.map
              (fun (key, flag) -> (key, Codex_json.Bool flag))
              settings.feature_overrides))
        fields
  in
  Codex_json.Object fields

(* telemetry_tags: only presence and enabled state leave the
   reader; explicitly configured default values still count as
   configured, missing keys as default, invalid as unknown. *)
let telemetry_tags contents =
  let unknown =
    [
      ("auto_update", "unknown");
      ("auto_update_setting", "unknown");
      ("update_interval_setting", "unknown");
      ("shutdown_grace_setting", "unknown");
    ]
  in
  match contents with
  | None ->
      [
        ("auto_update", "enabled");
        ("auto_update_setting", "default");
        ("update_interval_setting", "default");
        ("shutdown_grace_setting", "default");
      ]
  | Some (Codex_json.Object fields as json) -> (
      match settings_of_json json with
      | Error _ -> unknown
      | Ok settings ->
          let updater_fields =
            match List.assoc_opt "updater" fields with
            | Some (Codex_json.Object updater) -> updater
            | _ -> []
          in
          let presence configured =
            if configured then "configured" else "default"
          in
          [
            ( "auto_update",
              if settings.auto_update_enabled then "enabled" else "disabled" );
            ( "auto_update_setting",
              presence (List.mem_assoc "autoUpdateEnabled" updater_fields) );
            ( "update_interval_setting",
              presence (List.mem_assoc "updateIntervalMinutes" updater_fields)
            );
            ( "shutdown_grace_setting",
              presence (List.mem_assoc "shutdownGraceSeconds" fields) );
          ])
  | Some _ -> unknown
