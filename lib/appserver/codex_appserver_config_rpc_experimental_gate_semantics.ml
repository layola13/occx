(* Completeness deepening round 25 (appserver round24 dispatch):
   executable config-RPC + experimental-capability-gate semantics
   for the 37 blocked config_rpc.rs and 11 blocked
   experimental_api.rs census entries (openai/codex 52baeae).
   Config read/requirements-read projections ride on the round-24
   config-manager service (layer merge, origins, exact-managed
   readonly, otel redaction, write/batch gates); this module adds
   the RPC surface: typed config projections (tools/web-search,
   apps incl. plugin tool merge and links null-vs-empty, desktop,
   browser/computer-use, forced workspace ids), requirements
   projection (announcements, speed policy, network review
   domains, remote-control/managed hooks, browser/computer
   schema, in-app updates, managed model policy), project-layer
   selection under managed root markers, pipelined write/read
   ordering, fresh-read external-edit pickup, and the
   experimentalApi capability gate (method and field reasons,
   -32600, no data).  Live app-server subprocess/filesystem
   backends remain pending per COVERAGE.md.  ococ overlap
   (config document editing) registered only, no linking. *)

module J = Codex_json
module G = Codex_appserver_config_manager_service_semantics
module S = Codex_appserver_config_service_processor_semantics

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/config_rpc.rs", 3194);
    ("app-server/tests/suite/v2/experimental_api.rs", 471);
  ]

let value_at = G.value_at
let object_fields = G.object_fields
let field name json = List.assoc_opt name (object_fields json)
let string_field name json =
  match field name json with Some (J.String s) -> Some s | _ -> None
let bool_field name json =
  match field name json with Some (J.Bool b) -> Some b | _ -> None
let opt_json = function None -> J.Null | Some v -> v
let opt_string_json = function None -> J.Null | Some s -> J.String s
let opt_bool_json = function None -> J.Null | Some b -> J.Bool b

(* ---------- experimentalApi capability gate ---------- *)

type rpc_error = { code : int; message : string; data : J.t option }

(* Methods whose whole surface is experimental: the reason is the
   method name itself. *)
let experimental_method_reason = function
  | "mock/experimentalMethod" -> Some "mock/experimentalMethod"
  | "thread/items/read" -> Some "thread/items/read"
  | "thread/realtime/start" -> Some "thread/realtime/start"
  | "thread/memoryMode/set" -> Some "thread/memoryMode/set"
  | "thread/settings/update" -> Some "thread/settings/update"
  | "turn/settings/update" -> Some "turn/settings/update"
  | _ -> None

(* Field-level reasons inside otherwise-stable params.  An
   experimental field is marked when present (Some), even if the
   value is empty; absent fields never gate. *)
let thread_start_field_reasons ~mock_experimental_field ~dynamic_tools
    ~granular_approval =
  List.filter_map
    (fun x -> x)
    [
      (match mock_experimental_field with
       | Some _ -> Some "thread/start.mockExperimentalField"
       | None -> None);
      (match dynamic_tools with
       | Some _ -> Some "thread/start.dynamicTools"
       | None -> None);
      (if granular_approval then Some "askForApproval.granular"
       else None);
    ]

let experimental_reason ~method_name ~field_reasons =
  match experimental_method_reason method_name with
  | Some _ as reason -> reason
  | None -> (
      match field_reasons with reason :: _ -> Some reason | [] -> None)

(* initialize capabilities: experimentalApi defaults to false when
   capabilities are absent or the flag is unset. *)
let experimental_api_of_capabilities = function
  | None -> false
  | Some caps -> Option.value (bool_field "experimentalApi" caps) ~default:false

let gate ~experimental_api ~method_name ~field_reasons =
  if experimental_api then Ok ()
  else
    match experimental_reason ~method_name ~field_reasons with
    | None -> Ok ()
    | Some reason ->
        Error
          {
            code = -32600;
            message = reason ^ " requires experimentalApi capability";
            data = None;
          }

(* ---------- requirements projection ---------- *)

let announcement_wire announcement =
  J.Object
    [
      ("id", opt_json (field "id" announcement));
      ("message", opt_json (field "message" announcement));
      ("title", opt_json (field "title" announcement));
      ("buttonLabel", opt_json (field "button_label" announcement));
    ]

let origin_policy_wire ~full policy =
  let get name = opt_json (field name policy) in
  let base =
    [
      ("access", get "access");
      ("downloads", get "downloads");
      ("uploads", get "uploads");
      ("fullCdpAccess", get "full_cdp_access");
    ]
  in
  if not full then J.Object base
  else
    J.Object
      (base
      @ [
          ("autoReview", get "auto_review");
          ("persistentApproval", get "persistent_approval");
          ("accessApprovalLifetime", get "access_approval_lifetime");
        ])

let browser_requirements_wire browser =
  let extension =
    match field "extension" browser with
    | None -> J.Null
    | Some ext ->
        J.Object
          [ ("requestHeaders", opt_json (field "request_headers" ext)) ]
  in
  let origins =
    match field "origins" browser with
    | None -> J.Null
    | Some (J.Object fields) ->
        J.Object
          (List.map
             (fun (origin, policy) ->
               (origin, origin_policy_wire ~full:true policy))
             fields)
    | Some other -> other
  in
  J.Object
    [
      ("extension", extension);
      ("allowWebmcp", opt_json (field "allow_webmcp" browser));
      ( "bypassNetworkSandboxPolicy",
        opt_json (field "bypass_network_sandbox_policy" browser) );
      ("allowHistoryAccess", opt_json (field "allow_history_access" browser));
      ("disableAutoReview", opt_json (field "disable_auto_review" browser));
      ( "allowGlobalPersistentApproval",
        opt_json (field "allow_global_persistent_approval" browser) );
      ( "defaultOriginPolicy",
        match field "default_origin_policy" browser with
        | None -> J.Null
        | Some policy -> origin_policy_wire ~full:true policy );
      ("origins", origins);
    ]

let computer_requirements_wire computer =
  let macos =
    match field "macos" computer with
    | None -> J.Null
    | Some macos ->
        J.Object [ ("bundleIds", opt_json (field "bundle_ids" macos)) ]
  in
  let windows =
    match field "windows" computer with
    | None -> J.Null
    | Some windows ->
        let exes =
          match field "exes" windows with
          | None -> J.Null
          | Some (J.Array items) ->
              J.Array
                (List.map
                   (fun exe ->
                     J.Object
                       [
                         ("publisherName", opt_json (field "publisher_name" exe));
                         ("productName", opt_json (field "product_name" exe));
                         ("binaryName", opt_json (field "binary_name" exe));
                         ("access", opt_json (field "access" exe));
                       ])
                   items)
          | Some other -> other
        in
        J.Object
          [ ("aumids", opt_json (field "aumids" windows)); ("exes", exes) ]
  in
  J.Object
    [
      ( "allowLockedComputerUse",
        opt_json (field "allow_locked_computer_use" computer) );
      ( "allowPersistentApproval",
        opt_json (field "allow_persistent_approval" computer) );
      ("defaultAppAccess", opt_json (field "default_app_access" computer));
      ("macos", macos);
      ("windows", windows);
    ]

let hook_handler_wire handler =
  match string_field "type" handler with
  | Some "mcp_tool" ->
      J.Object
        [
          ("type", J.String "mcpTool");
          ("server", opt_json (field "server" handler));
          ("tool", opt_json (field "tool" handler));
          ("input", opt_json (field "input" handler));
          ("timeoutSec", opt_json (field "timeout" handler));
          ("statusMessage", opt_json (field "statusMessage" handler));
          ("onFailure", opt_json (field "onFailure" handler));
          ( "includeWorkspaceRoots",
            J.Bool
              (Option.value (bool_field "includeWorkspaceRoots" handler)
                 ~default:false) );
          ( "additionalContextLimit",
            opt_json (field "additionalContextLimit" handler) );
        ]
  | _ ->
      J.Object
        [
          ("type", J.String "command");
          ("command", opt_json (field "command" handler));
          ("commandWindows", opt_json (field "command_windows" handler));
          ("timeoutSec", opt_json (field "timeout" handler));
          ( "async",
            J.Bool (Option.value (bool_field "async" handler) ~default:false)
          );
          ("statusMessage", opt_json (field "statusMessage" handler));
          ("onFailure", opt_json (field "onFailure" handler));
          ( "includeWorkspaceRoots",
            J.Bool
              (Option.value (bool_field "includeWorkspaceRoots" handler)
                 ~default:false) );
          ( "additionalContextLimit",
            opt_json (field "additionalContextLimit" handler) );
        ]

let hooks_wire hooks =
  let groups event =
    match field event hooks with
    | Some (J.Array groups) ->
        J.Array
          (List.map
             (fun group ->
               J.Object
                 [
                   ("matcher", opt_json (field "matcher" group));
                   ( "hooks",
                     match field "hooks" group with
                     | Some (J.Array handlers) ->
                         J.Array (List.map hook_handler_wire handlers)
                     | _ -> J.Array [] );
                 ])
             groups)
    | _ -> J.Array []
  in
  J.Object [ ("preToolUse", groups "PreToolUse") ]

let network_requirements_wire network =
  let allowed =
    match field "allowed_domains" network with
    | Some (J.Array domains) -> Some domains
    | _ -> None
  in
  let domains =
    match allowed with
    | None -> J.Null
    | Some domains ->
        J.Object
          (List.filter_map
             (function
               | J.String domain -> Some (domain, J.String "allow")
               | _ -> None)
             domains)
  in
  J.Object
    [
      ("enabled", opt_json (field "enabled" network));
      ("httpPort", opt_json (field "http_port" network));
      ("socksPort", opt_json (field "socks_port" network));
      ("allowUpstreamProxy", opt_json (field "allow_upstream_proxy" network));
      ( "dangerouslyAllowNonLoopbackProxy",
        opt_json (field "dangerously_allow_non_loopback_proxy" network) );
      ( "dangerouslyAllowAllUnixSockets",
        opt_json (field "dangerously_allow_all_unix_sockets" network) );
      ("domains", domains);
      ("reviewDomains", opt_json (field "review_domains" network));
      ( "managedAllowedDomainsOnly",
        opt_json (field "managed_allowed_domains_only" network) );
      ( "allowedDomains",
        match allowed with None -> J.Null | Some d -> J.Array d );
      ("deniedDomains", opt_json (field "denied_domains" network));
      ("unixSockets", opt_json (field "unix_sockets" network));
      ("allowUnixSockets", opt_json (field "allow_unix_sockets" network));
      ("allowLocalBinding", opt_json (field "allow_local_binding" network));
    ]

type requirements_read = {
  requirements : J.t option;
  supports_independent_speed_modes : bool option;
}

(* Project the enterprise requirements TOML (as JSON) onto the
   configRequirements/read wire shape.  [allow_local] reports the
   effective value: unset means true, independently of
   [allow_remote_control].  Speed modes are independent feature
   requirements; the response advertises support unconditionally. *)
let requirements_read (req : G.requirements) =
  let toml = req.G.toml in
  let announcements =
    match field "workspace_announcements" toml with
    | Some (J.Array items) -> J.Array (List.map announcement_wire items)
    | _ -> J.Null
  in
  let feature_requirements =
    match req.G.feature_requirements with
    | [] -> J.Null
    | features ->
        J.Object (List.map (fun (name, on) -> (name, J.Bool on)) features)
  in
  let auto_review =
    match field "auto_review" toml with
    | None -> J.Null
    | Some review ->
        J.Object
          [
            ("requiredOnModels", opt_json (field "required_on_models" review));
            ("ignoreRules", opt_json (field "ignore_rules" review));
          ]
  in
  let models =
    match value_at toml [ "models"; "new_thread" ] with
    | None -> J.Null
    | Some defaults ->
        J.Object
          [
            ( "newThread",
              J.Object
                [
                  ("model", opt_json (field "model" defaults));
                  ( "modelReasoningEffort",
                    opt_json (field "model_reasoning_effort" defaults) );
                  ("serviceTier", opt_json (field "service_tier" defaults));
                ] );
          ]
  in
  let requirements =
    J.Object
      [
        ("workspaceAnnouncements", announcements);
        ("featureRequirements", feature_requirements);
        ( "network",
          match field "experimental_network" toml with
          | None -> J.Null
          | Some network -> network_requirements_wire network );
        ( "allowLocal",
          J.Bool (Option.value (bool_field "allow_local" toml) ~default:true)
        );
        ("allowRemoteControl", opt_json (field "allow_remote_control" toml));
        ( "hooks",
          match field "hooks" toml with
          | None -> J.Null
          | Some hooks -> hooks_wire hooks );
        ( "allowBrowserAndComputerUse",
          opt_json (field "allow_browser_and_computer_use" toml) );
        ( "browserUse",
          match field "browser_use" toml with
          | None -> J.Null
          | Some browser -> browser_requirements_wire browser );
        ( "computerUse",
          match field "computer_use" toml with
          | None -> J.Null
          | Some computer -> computer_requirements_wire computer );
        ( "additionalDeveloperInstructions",
          opt_json (field "additional_developer_instructions" toml) );
        ("autoReview", auto_review);
        ("models", models);
        ( "cliAuthCredentialsStore",
          opt_json (field "cli_auth_credentials_store" toml) );
        ("chatgptBaseUrl", opt_json (field "chatgpt_base_url" toml));
      ]
  in
  {
    requirements = Some requirements;
    supports_independent_speed_modes = Some true;
  }

(* ---------- typed config projections ---------- *)

type forced_workspace_ids = Single of string | Multiple of string list

let forced_workspace_ids config =
  match field "forced_chatgpt_workspace_id" config with
  | Some (J.String id) -> Some (Single id)
  | Some (J.Array ids) ->
      Some
        (Multiple
           (List.filter_map (function J.String id -> Some id | _ -> None) ids))
  | _ -> None

(* tools.web_search: a table projects typed fields (location
   region null-filled); a legacy boolean is ignored (None), as is
   absence. *)
let tools_web_search config =
  match value_at config [ "tools"; "web_search" ] with
  | Some (J.Object _ as search) ->
      let location =
        match field "location" search with
        | Some (J.Object _ as loc) ->
            J.Object
              [
                ("country", opt_json (field "country" loc));
                ("region", opt_json (field "region" loc));
                ("city", opt_json (field "city" loc));
                ("timezone", opt_json (field "timezone" loc));
              ]
        | _ -> J.Null
      in
      Some
        (J.Object
           [
             ("contextSize", opt_json (field "context_size" search));
             ("allowedDomains", opt_json (field "allowed_domains" search));
             ("location", location);
           ])
  | _ -> None

let app_config_wire app =
  let links =
    match field "links" app with
    | None -> J.Null
    | Some (J.Object fields) ->
        J.Object
          (List.map
             (fun (name, link) ->
               ( name,
                 J.Object
                   [
                     ( "approvalsReviewer",
                       opt_json (field "approvals_reviewer" link) );
                     ( "defaultToolsApprovalMode",
                       opt_json (field "default_tools_approval_mode" link) );
                   ] ))
             fields)
    | Some other -> other
  in
  J.Object
    [
      ( "enabled",
        J.Bool (Option.value (bool_field "enabled" app) ~default:true) );
      ("omitToolsFrom", opt_json (field "omit_tools_from" app));
      ("approvalsReviewer", opt_json (field "approvals_reviewer" app));
      ("destructiveEnabled", opt_json (field "destructive_enabled" app));
      ("openWorldEnabled", opt_json (field "open_world_enabled" app));
      ( "defaultToolsApprovalMode",
        opt_json (field "default_tools_approval_mode" app) );
      ("defaultToolsEnabled", opt_json (field "default_tools_enabled" app));
      ("tools", opt_json (field "tools" app));
      ("links", links);
    ]

(* Plugin app entries contribute their per-tool settings into the
   matching app (plugin tool fields win); other app fields are
   not overridden by the plugin entry. *)
let merge_plugin_app_tools config apps =
  let plugin_apps =
    match field "plugins" config with
    | Some (J.Object plugins) ->
        List.concat_map
          (fun (_plugin, plugin_config) ->
            match field "apps" plugin_config with
            | Some (J.Object entries) -> entries
            | _ -> [])
          plugins
    | _ -> []
  in
  List.map
    (fun (name, app) ->
      match List.assoc_opt name plugin_apps with
      | None -> (name, app)
      | Some plugin_app -> (
          match field "tools" plugin_app with
          | Some (J.Object plugin_tools) ->
              let existing =
                match field "tools" app with
                | Some (J.Object tools) -> tools
                | _ -> []
              in
              let merged =
                List.fold_left
                  (fun acc (tool, settings) ->
                    let base =
                      match List.assoc_opt tool acc with
                      | Some (J.Object fields) -> fields
                      | _ -> []
                    in
                    let fields =
                      List.fold_left
                        (fun acc (key, value) ->
                          (key, value) :: List.remove_assoc key acc)
                        base (object_fields settings)
                    in
                    (tool, J.Object fields) :: List.remove_assoc tool acc)
                  existing plugin_tools
              in
              let app =
                J.Object
                  (("tools", J.Object merged)
                  :: List.remove_assoc "tools" (object_fields app))
              in
              (name, app)
          | _ -> (name, app)))
    apps

let apps_projection config =
  match field "apps" config with
  | Some (J.Object entries) ->
      let default =
        match List.assoc_opt "_default" entries with
        | None -> J.Null
        | Some defaults ->
            J.Object
              [
                ( "enabled",
                  J.Bool
                    (Option.value (bool_field "enabled" defaults)
                       ~default:true) );
                ( "approvalsReviewer",
                  opt_json (field "approvals_reviewer" defaults) );
                ( "destructiveEnabled",
                  J.Bool
                    (Option.value (bool_field "destructive_enabled" defaults)
                       ~default:true) );
                ( "openWorldEnabled",
                  J.Bool
                    (Option.value (bool_field "open_world_enabled" defaults)
                       ~default:true) );
                ( "defaultToolsApprovalMode",
                  opt_json (field "default_tools_approval_mode" defaults) );
              ]
      in
      let apps =
        List.filter (fun (name, _) -> name <> "_default") entries
        |> merge_plugin_app_tools config
      in
      Some
        (J.Object
           [
             ("default", default);
             ( "apps",
               J.Object
                 (List.map (fun (name, app) -> (name, app_config_wire app)) apps)
             );
           ])
  | _ -> None

let browser_config_wire browser =
  let policy name =
    match field name browser with
    | None -> J.Null
    | Some policy -> origin_policy_wire ~full:false policy
  in
  let origins =
    match field "origins" browser with
    | None -> J.Null
    | Some (J.Object fields) ->
        J.Object
          (List.map
             (fun (origin, p) -> (origin, origin_policy_wire ~full:false p))
             fields)
    | Some other -> other
  in
  J.Object
    [
      ("allowHistoryAccess", opt_json (field "allow_history_access" browser));
      ("defaultOriginPolicy", policy "default_origin_policy");
      ("origins", origins);
    ]

let computer_config_wire computer =
  (* Same shape as the requirements projection minus the
     requirement-only gates; reuse it and drop those fields. *)
  match computer_requirements_wire computer with
  | J.Object fields ->
      J.Object
        (List.filter
           (fun (name, _) ->
             name <> "allowLockedComputerUse"
             && name <> "allowPersistentApproval")
           fields)
  | other -> other

(* Managed guardian-v1 requirement (allowed reviewers pinned to
   auto_review) forces features.guardianv2 off in the effective
   config even when the user enabled it. *)
let apply_guardian_requirement (req : G.requirements) config =
  match field "allowed_approvals_reviewers" req.G.toml with
  | Some (J.Array [ J.String "auto_review" ]) ->
      G.set_at_path config [ "features"; "guardianv2" ] (J.Bool false)
  | _ -> config

(* ---------- config/read over the service ---------- *)

let default_session_flags =
  J.Object
    [
      ( "features",
        J.Object
          [
            ("tool_suggest", J.Bool false);
            ("recommended_plugins", J.Bool false);
          ] );
    ]

(* Standard layer stack, low to high: system, user, project(s),
   session flags, legacy managed.  The session-flags layer always
   carries the tool_suggest/recommended_plugins defaults unless
   overridden. *)
let make_rpc_service ~home ?user_path ?document ?user_config ?system_config
    ?project_layers ?session_flags ?managed_config ?requirements () =
  let lower_layers =
    match system_config with
    | None -> []
    | Some config -> [ G.make_layer (G.System "/etc/codex/config.toml") config ]
  in
  let flags =
    G.merge_config default_session_flags
      (Option.value session_flags ~default:(J.Object []))
  in
  let upper_layers =
    Option.value project_layers ~default:[]
    @ [ G.make_layer G.Session_flags flags ]
    @
    match managed_config with
    | None -> []
    | Some (file, config) -> [ G.make_layer (G.Legacy_managed_file file) config ]
  in
  G.make_service ~home ?user_path ?document ?user_config ~lower_layers
    ~upper_layers ?requirements ()

type config_read = {
  config : J.t;
  origins : (string * G.layer_source) list;
  layers : (G.layer_source * J.t) list;
}

(* Array leaves gain per-index origin entries (path.0, path.1, ...)
   sharing the leaf's origin, matching upstream origin keys. *)
let expand_array_origins config origins =
  origins
  @ List.concat_map
      (fun (path, source) ->
        let segments = String.split_on_char '.' path in
        match value_at config segments with
        | Some (J.Array items) ->
            List.concat
              (List.mapi
                 (fun i item ->
                   let item_path = path ^ "." ^ string_of_int i in
                   (item_path, source)
                   ::
                   (match item with
                    | J.Object fields ->
                        List.map
                          (fun (key, _) -> (item_path ^ "." ^ key, source))
                          fields
                    | _ -> []))
                 items)
        | _ -> [])
      origins

(* Plugin app tool settings materialize into the effective apps
   table; their origins follow the plugin entry they came from. *)
let materialize_plugin_app_tools config origins =
  match field "apps" config with
  | Some (J.Object entries) ->
      let merged = merge_plugin_app_tools config entries in
      let config =
        G.set_at_path config [ "apps" ] (J.Object merged)
      in
      let plugin_origins =
        match field "plugins" config with
        | Some (J.Object plugins) ->
            List.concat_map
              (fun (plugin, plugin_config) ->
                match field "apps" plugin_config with
                | Some (J.Object apps) ->
                    List.concat_map
                      (fun (app, app_config) ->
                        match field "tools" app_config with
                        | Some (J.Object tools) ->
                            List.concat_map
                              (fun (tool, settings) ->
                                List.filter_map
                                  (fun (key, _) ->
                                    let plugin_path =
                                      "plugins." ^ plugin ^ ".apps." ^ app
                                      ^ ".tools." ^ tool ^ "." ^ key
                                    in
                                    match List.assoc_opt plugin_path origins with
                                    | Some source ->
                                        Some
                                          ( "apps." ^ app ^ ".tools." ^ tool
                                            ^ "." ^ key,
                                            source )
                                    | None -> None)
                                  (object_fields settings))
                              tools
                        | _ -> [])
                      apps
                | _ -> [])
              plugins
        | _ -> []
      in
      (config, origins @ plugin_origins)
  | _ -> (config, origins)

let config_read service ~include_layers ~exclude_origins =
  let read = G.read_service service ~include_layers in
  let config = apply_guardian_requirement service.G.requirements read.G.config in
  let config, origins = materialize_plugin_app_tools config read.G.origins in
  {
    config;
    origins =
      (if exclude_origins then []
       else expand_array_origins config origins);
    layers = (if include_layers then read.G.layers else []);
  }

(* A read with a cwd reloads the user document first, so external
   edits are picked up even for a relative cwd ("."). *)
let config_read_fresh service ~reload ~include_layers ~exclude_origins ~cwd =
  (match cwd with Some _ -> reload service | None -> ());
  config_read service ~include_layers ~exclude_origins

(* ---------- project-layer selection ---------- *)

type project_candidate = {
  dot_codex_folder : string;
  config : J.t;
  has_root_marker : bool;
}

(* Candidates are ordered ancestor-first, cwd last.  With managed
   root markers empty, only the cwd's own .codex layer loads;
   otherwise layers load from the nearest marker ancestor down
   to the cwd.  Untrusted projects load disabled. *)
let select_project_layers ~root_markers ~trusted candidates =
  let selected =
    match root_markers with
    | [] -> (
        match List.rev candidates with
        | cwd :: _ -> [ cwd ]
        | [] -> [])
    | _ ->
        let rec from_marker = function
          | [] -> []
          | candidate :: rest ->
              if candidate.has_root_marker then candidate :: rest
              else from_marker rest
        in
        from_marker candidates
  in
  List.map
    (fun candidate ->
      let layer =
        G.make_layer (G.Project candidate.dot_codex_folder) candidate.config
      in
      if trusted then layer else { layer with G.disabled = true })
    selected

(* ---------- pipelined write/read ordering ---------- *)

type pipeline_op =
  | Pipeline_write of
      (string * J.t option * G.merge_strategy)
  | Pipeline_read

(* Requests submitted back-to-back execute in submission order on
   the config queue, so a read pipelined after a write observes
   the written value. *)
let run_pipeline service ops =
  List.map
    (function
      | Pipeline_write (key_path, value, strategy) ->
          `Write
            (G.write_value service ~file_path:None ~key_path ~value ~strategy
               ~expected_version:None)
      | Pipeline_read ->
          `Read (config_read service ~include_layers:false ~exclude_origins:false))
    ops

(* ---------- write surface (delegates to the service gates) ---------- *)

let value_write service ~file_path ~key_path ~value ~strategy ~expected_version =
  G.write_value service ~file_path ~key_path ~value ~strategy ~expected_version

let batch_write service ~file_path ~expected_version edits =
  G.batch_write service ~file_path ~expected_version edits

let write_error_code = function
  | Error e -> (
      match S.config_manager_write_error_code e with
      | Some code -> Some (S.config_write_error_code_wire code)
      | None -> None)
  | Ok _ -> None

let write_error_message = function
  | Error e -> S.config_manager_error_message e
  | Ok _ -> ""

(* Exact-managed auth settings are readonly through the RPC write
   surface; declaring them as exact paths is the whole gate. *)
let managed_auth_requirements ~cli_auth_credentials_store ~chatgpt_base_url =
  {
    G.toml =
      J.Object
        [
          ("cli_auth_credentials_store", J.String cli_auth_credentials_store);
          ("chatgpt_base_url", J.String chatgpt_base_url);
        ];
    G.exact_paths =
      [ [ "cli_auth_credentials_store" ]; [ "chatgpt_base_url" ] ];
    G.feature_requirements = [];
  }
