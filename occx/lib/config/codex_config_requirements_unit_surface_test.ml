(* Upstream unit-test assertion-semantics pins, completeness round:
   config_requirements_tests, requirements_merge_tests,
   mcp_requirements_tests, requirements_exec_policy_tests,
   requirements_layers/{policy,stack}_tests, loader/requirements_tests.
   Semantic 1:1 (input -> output/state/error), not test-shape copying. *)

module T = Codex_config.Codex_toml
module Req = Codex_config.Codex_config_requirements
module Typed = Codex_config.Codex_config_requirements_typed_surface
module Loader = Codex_config.Codex_config_loader
module Surface = Codex_config.Codex_config_loader_state_surface
module Guardian = Codex_config.Codex_config_guardian_policy_refresh
module LS = Codex_config.Codex_config_layer_source
module Ty = Codex_config.Codex_config_toml_types
module Otel = Codex_config.Codex_config_plugin_archive_download
module Mcp = Codex_config.Codex_config_mcp

let results : (string, bool) Hashtbl.t = Hashtbl.create 256

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let parse src =
  match T.parse src with Ok v -> v | Error e -> failwith e.message

let valid src = Result.is_ok (Typed.validate_requirements_toml (parse src))

let invalid_exact src expected =
  match Typed.validate_requirements_toml (parse src) with
  | Error e -> e = expected
  | Ok () -> false

let empty src = Typed.requirements_toml_is_empty (parse src)
let get path src = T.get_path path (parse src)

let view src =
  match Typed.constrained_view_of (parse src) with
  | Ok v -> Some v
  | Error _ -> None

let layer id contents : Req.requirements_layer_entry =
  {
    Req.source =
      Req.Enterprise_managed { id; name = "Layer " ^ id };
    contents;
    base_dir = None;
  }

let mdm_layer contents : Req.requirements_layer_entry =
  {
    Req.source =
      Req.Mdm_managed_preferences
        { domain = "com.openai.codex"; key = "requirements_toml_base64" };
    contents;
    base_dir = None;
  }

let system_layer contents : Req.requirements_layer_entry =
  {
    Req.source =
      Req.System_requirements_toml { file = "/etc/codex/requirements.toml" };
    contents;
    base_dir = None;
  }

let gateway_auth =
  "authorization_url = 'https://login.example/authorize'\n\
   token_url = 'https://login.example/token'\n\
   client_id = 'native-client'\n\
   scopes = ['gateway.access', 'offline_access']\n"

let mdm_gateway_with settings =
  mdm_layer
    (settings ^ "\n[gateway]\nbase_url = 'https://new.example/team/'\n\
     [gateway.auth]\n" ^ gateway_auth)

let mdm_gateway = mdm_gateway_with ""

let compose layers =
  Req.compose_requirements ~hostname:None layers

let composed_get path layers =
  match compose layers with
  | Ok (Some req) -> T.get_path path req.Req.raw
  | _ -> None

let rec canon = function
  | T.Table entries ->
      T.Table
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canon v)) entries))
  | T.Array xs -> T.Array (List.map canon xs)
  | v -> v

(* upstream assert_composed / expected_requirements: the whole
   composed TOML, not one leaf *)
let composed_eq layers expected =
  match compose layers with
  | Ok (Some req) -> canon req.Req.raw = canon (parse expected)
  | _ -> false

let named_layer id name contents : Req.requirements_layer_entry =
  {
    Req.source = Req.Enterprise_managed { id; name };
    contents;
    base_dir = None;
  }

let composed_err_exact layers expected =
  match compose layers with
  | Error e -> Req.composition_error_to_string e = expected
  | Ok _ -> false

(* round 23: one Unknown layer with explicit base facts; parse
   errors name the layer exactly as composition reports them. *)
let based_layer base_dir contents : Req.requirements_layer_entry =
  { Req.source = Req.Unknown; contents; base_dir }

let deny_read_composed base_dir pattern =
  composed_get
    [ "permissions"; "filesystem"; "deny_read" ]
    [
      based_layer base_dir
        (Printf.sprintf "[permissions.filesystem]\ndeny_read = ['%s']\n"
           pattern);
    ]

let deny_read_err_exact base_dir pattern message =
  composed_err_exact
    [
      based_layer base_dir
        (Printf.sprintf "[permissions.filesystem]\ndeny_read = ['%s']\n"
           pattern);
    ]
    ("failed to parse requirements layer <unspecified>: " ^ message)

let into_get path sourced = T.get_path path (Typed.into_toml sourced)

(* ---------- config_requirements_tests ---------- *)

let () =
  check "rejects_invalid_workspace_announcements"
    (List.for_all
       (fun (entries, expected) ->
         invalid_exact
           ("workspace_announcements = [" ^ entries ^ "]")
           expected)
       [
         ( "['a', 'Notice']",
           "workspace_announcements[0] must be a table with id and \
            message" );
         ("{ message = 'Notice' }",
          "workspace_announcements[0].id must be a string");
         ("{ id = 'a' }",
          "workspace_announcements[0].message must be a string");
         ( "{ id = 1, message = 'Notice' }",
           "workspace_announcements[0].id must be a string" );
         ( "{ id = 'a', message = false }",
           "workspace_announcements[0].message must be a string" );
         ( "{ id = '  ', message = 'Notice' }",
           "workspace_announcements[0].id must be nonblank and unique" );
         ( "{ id = 'a', message = '  ' }",
           "workspace_announcements[0].message must be nonblank and at \
            most 500 characters" );
         ( "{ id = 'a', message = 'Notice', title = '  ' }",
           "workspace_announcements[0].title must be nonblank and at \
            most 100 characters" );
         ( "{ id = 'a', message = 'Notice', button_label = '  ' }",
           "workspace_announcements[0].button_label must be nonblank \
            and at most 100 characters" );
         ( "{ id = 'a', message = 'First' }, { id = 'a', message = \
            'Second' }",
           "workspace_announcements[1].id must be nonblank and unique" );
       ]
    && (let repeat n =
          String.concat "" (List.init n (fun _ -> "\xc3\xa9"))
        in
        (* upstream MAX_MESSAGE_CHARS=500 / MAX_LABEL_CHARS=100, counted
           in chars (\xc3\xa9 is one char, two bytes) *)
        invalid_exact
          ("workspace_announcements = [{ id = 'a', message = '"
          ^ repeat 501 ^ "' }]")
          "workspace_announcements[0].message must be nonblank and at \
           most 500 characters"
        && invalid_exact
             ("workspace_announcements = [{ id = 'a', message = 'Notice', \
               title = '" ^ repeat 101 ^ "' }]")
             "workspace_announcements[0].title must be nonblank and at \
              most 100 characters"
        && invalid_exact
             ("workspace_announcements = [{ id = 'a', message = 'Notice', \
               button_label = '" ^ repeat 101 ^ "' }]")
             "workspace_announcements[0].button_label must be nonblank \
              and at most 100 characters"
        && valid
             ("workspace_announcements = [{ id = 'a', message = '"
             ^ repeat 500 ^ "', title = '" ^ repeat 100
             ^ "', button_label = '" ^ repeat 100 ^ "' }]"))
    && valid
         "workspace_announcements = [{ id = 'a', message = 'Notice' }]");
  check "exact_requirement_for_config_path_matches_overlapping_paths"
    (let req =
       match
         Req.decode_requirements ~source:Req.Unknown
           (parse
              "cli_auth_credentials_store = 'ephemeral'\n\
               chatgpt_base_url = 'https://managed.example/backend-api/'\n\
               sqlite_home = '/tmp/managed'\nlog_dir = '/tmp/managed'\n\
               model_catalog_json = '/tmp/managed'\n\
               check_for_update_on_startup = false\n\
               allow_login_shell = false\n[feedback]\nenabled = false\n")
       with
       | Ok req -> req
       | Error e -> failwith e
     in
     List.for_all
       (fun (segments, expected) ->
         Req.exact_requirement_for_config_path req segments = expected)
       [
         ([ "cli_auth_credentials_store" ], Some "cli_auth_credentials_store");
         ([ "chatgpt_base_url" ], Some "chatgpt_base_url");
         ([ "sqlite_home" ], Some "sqlite_home");
         ([ "feedback"; "enabled" ], Some "feedback.enabled");
         ([ "feedback" ], Some "feedback.enabled");
         ([ "feedback"; "other" ], None);
         ([ "windows"; "sandbox" ], None);
       ]);
  check "otel_requirements_project_exact_values_and_lock_only_managed_map_entries"
    (let requirements =
       parse
         "[otel]\ntool_result = { max_bytes = 1024 }\n\
          headers_helper = '/opt/company/otel-headers'\n\
          log_user_prompt = false\nenvironment = 'managed'\n\
          exporter = 'none'\n\
          span_attributes = { 'service.name' = 'managed' }\n\
          tracestate = { managed = { tenant = 'enterprise' }, empty = {} }\n"
     in
     let configured =
       parse
         "[otel]\ntool_result = { max_bytes = 4096 }\n\
          headers_helper = 'user-headers'\nlog_user_prompt = true\n\
          environment = 'user'\nexporter = 'statsig'\n\
          span_attributes = { 'service.name' = 'user', other = 'preserved' }\n\
          tracestate = { managed = { tenant = 'user', region = 'us' }, \
          other = { keep = 'yes' } }\n"
     in
     let applied = Typed.apply_otel_exact requirements configured in
     T.get_path [ "otel"; "tool_result"; "max_bytes" ] applied
     = Some (T.Integer 1024L)
     && T.get_path [ "otel"; "span_attributes"; "service.name" ] applied
        = Some (T.String "managed")
     && T.get_path [ "otel"; "span_attributes"; "other" ] applied
        = Some (T.String "preserved")
     && T.get_path [ "otel"; "tracestate"; "managed"; "tenant" ] applied
        = Some (T.String "enterprise")
     && T.get_path [ "otel"; "tracestate"; "managed"; "region" ] applied
        = Some (T.String "us")
     && Typed.otel_exact_requirement_for_path requirements [ "otel" ]
        = Some "otel.tool_result"
     && Typed.otel_exact_requirement_for_path requirements
          [ "otel"; "span_attributes"; "other" ]
        = None
     && Typed.otel_exact_requirement_for_path requirements
          [ "otel"; "tracestate"; "managed"; "region" ]
        = None
     && empty "[otel]\n"
     && empty "[otel.span_attributes]\n"
     && empty "[otel.tracestate.empty]\n"
     (* OtelRequirementsToml deny_unknown_fields + field types *)
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "[otel]\ntypo = true\n", "unknown field `typo` in otel" );
            ( "otel = 1\n",
              "invalid type: integer `1`, expected a table for `otel`" );
            ( "[otel]\nheaders_helper = 1\n",
              "invalid type: integer `1`, expected a string for `otel.headers_helper`" );
            ( "[otel]\nenvironment = 1\n",
              "invalid type: integer `1`, expected a string for `otel.environment`" );
            ( "[otel]\nheaders_helper_refresh_interval_ms = 0\n",
              "invalid value: integer `0`, expected a nonzero u64 for \
               `otel.headers_helper_refresh_interval_ms`" );
            ( "[otel]\nheaders_helper_refresh_interval_ms = -5\n",
              "invalid value: integer `-5`, expected a nonzero u64 for \
               `otel.headers_helper_refresh_interval_ms`" );
            ( "[otel]\nheaders_helper_refresh_interval_ms = 'x'\n",
              "invalid type for \
               `otel.headers_helper_refresh_interval_ms`, expected a \
               nonzero u64" );
            ( "[otel]\nlog_sse_deltas = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `otel.log_sse_deltas`" );
            ( "[otel]\nlog_user_prompt = 1\n",
              "invalid type: integer `1`, expected a boolean for `otel.log_user_prompt`" );
            ( "[otel]\nlog_agent_responses = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `otel.log_agent_responses`" );
            ( "[otel]\nlog_guardian_assessments = 1\n",
              "invalid type: integer `1`, expected a boolean for \
               `otel.log_guardian_assessments`" );
            ( "[otel]\nexporter = 'bogus'\n",
              "unknown variant `bogus` for `otel.exporter`, expected \
               `none`, `gateway`, `statsig`, `otlp-http` or `otlp-grpc`" );
            ( "[otel]\ntrace_exporter = 1\n",
              "invalid type for `otel.trace_exporter`, expected an OTEL \
               exporter" );
            ( "[otel.exporter.otlp-http]\nprotocol = 'binary'\n",
              "missing field `endpoint` in `otel.exporter.otlp-http`" );
            ( "[otel.exporter.otlp-http]\nendpoint = 'https://x'\n",
              "missing field `protocol` in `otel.exporter.otlp-http`" );
            ( "[otel.exporter.otlp-http]\nendpoint = 'https://x'\n\
               protocol = 'xml'\n",
              "unknown variant `xml` for \
               `otel.exporter.otlp-http.protocol`, expected `binary`, \
               `json`" );
            ( "[otel.exporter.otlp-grpc]\nendpoint = 1\n",
              "invalid type for `otel.exporter.otlp-grpc.endpoint`, \
               expected a string" );
            ( "[otel.metrics_exporter.otlp-http]\nendpoint = 'https://x'\n\
               protocol = 'json'\nheaders = { auth = 1 }\n",
              "invalid type for \
               `otel.metrics_exporter.otlp-http.headers.auth`, expected a \
               string" );
            ( "[otel]\nspan_attributes = { k = 1 }\n",
              "invalid type: integer `1`, expected a string for \
               `otel.span_attributes.k`" );
            ( "[otel]\nresource_attributes = 'x'\n",
              "invalid type: string \"x\", expected a table for \
               `otel.resource_attributes`" );
            ( "[otel.tracestate.managed]\ntenant = 1\n",
              "invalid type: integer `1`, expected a string for \
               `otel.tracestate.managed.tenant`" );
            ( "[otel]\ntool_result = 1\n",
              "invalid type: integer `1`, expected a table for `otel.tool_result`" );
            ( "[otel.tool_result]\nmax_bytes = -1\n",
              "invalid type for `otel.tool_result.max_bytes`, expected a \
               nonnegative integer" );
          ]
     && List.for_all valid
          [
            "[otel]\nexporter = 'gateway'\n";
            "[otel]\nheaders_helper_refresh_interval_ms = 1\n";
            "[otel.exporter.otlp-http]\nendpoint = 'https://x'\n\
             protocol = 'binary'\nheaders = { auth = 'v' }\n";
            "[otel.trace_exporter.otlp-grpc]\nendpoint = 'https://x'\n";
            "[otel]\nspan_attributes = { k = 'v' }\n\
             tracestate = { m = { t = 'v' } }\n";
          ]);
  check "deserialize_allow_managed_hooks_only"
    (match
       Req.decode_requirements ~source:Req.Unknown
         (parse "allow_managed_hooks_only = true\n")
     with
    | Ok req ->
        req.Req.allow_managed_hooks_only = Some true
        && not (empty "allow_managed_hooks_only = true\n")
        && empty ""
        (* no deny_unknown_fields on ConfigRequirementsToml *)
        && valid "future_managed_key = 1\n"
        && valid "[future_managed_table]\nx = 'y'\n"
        && List.for_all valid
             [
               "cli_auth_credentials_store = 'file'\n";
               "cli_auth_credentials_store = 'keyring'\n";
               "cli_auth_credentials_store = 'auto'\n";
               "cli_auth_credentials_store = 'ephemeral'\n";
               "enforce_residency = 'us'\n";
               "allowed_login_methods = ['chatgpt', 'api']\n";
               "allowed_login_methods = []\n";
             ]
        && List.for_all
             (fun (src, expected) -> invalid_exact src expected)
             [
               ( "cli_auth_credentials_store = 'vault'\n",
                 "unknown variant `vault` for \
                  `cli_auth_credentials_store`, expected `file`, \
                  `keyring`, `auto`, `ephemeral`" );
               ( "cli_auth_credentials_store = 1\n",
                 "invalid type: integer `1`, expected a string for \
                  `cli_auth_credentials_store`" );
               ( "enforce_residency = 'eu'\n",
                 "unknown variant `eu` for `enforce_residency`, expected \
                  `us`" );
               ( "enforce_residency = 1\n",
                 "invalid type: integer `1`, expected a string for `enforce_residency`" );
               ( "allowed_login_methods = ['sso']\n",
                 "unknown variant `sso` for `allowed_login_methods`" );
               ( "allowed_login_methods = [1]\n",
                 "invalid type: integer `1`, expected a string for \
                  `allowed_login_methods`" );
               ( "allowed_login_methods = 'chatgpt'\n",
                 "invalid type: string \"chatgpt\", expected a list of strings for \
                  `allowed_login_methods`" );
             ]
    | Error _ -> false);
  check "allow_managed_hooks_only_false_is_still_configured"
    (get [ "allow_managed_hooks_only" ] "allow_managed_hooks_only = false\n"
     = Some (T.Boolean false)
    && not (empty "allow_managed_hooks_only = false\n")
    && empty ""
    && composed_get [ "allow_managed_hooks_only" ]
         [ layer "req" "allow_managed_hooks_only = false\n" ]
       = Some (T.Boolean false));
  check "deserialize_managed_permission_profiles"
    (let src =
       "default_permissions = 'managed-standard'\n\
        [allowed_permission_profiles]\nmanaged-standard = true\n\
        managed-build = true\n[permissions.managed-standard]\n\
        extends = ':workspace'\n[permissions.managed-build]\n\
        extends = 'managed-standard'\n"
     in
     valid src && not (empty src)
     && get [ "default_permissions" ] src
        = Some (T.String "managed-standard")
     && get [ "allowed_permission_profiles"; "managed-build" ] src
        = Some (T.Boolean true)
     && get [ "allowed_permission_profiles"; "managed-standard" ] src
        = Some (T.Boolean true)
     && get [ "permissions"; "managed-standard"; "extends" ] src
        = Some (T.String ":workspace")
     && get [ "permissions"; "managed-build"; "extends" ] src
        = Some (T.String "managed-standard")
     (* round 21: PermissionProfileToml / shared tables deserialize
        exactly instead of being dropped by the profile composer;
        schemars-only deny means unknown profile/network/credential
        keys stay ignored *)
     && List.for_all
          (fun (src, message) -> invalid_exact src message)
          [
            ("permissions = 7\n", "invalid type: integer `7`, expected a table for \
                                   `permissions`");
            ( "[permissions]\nbuild = 7\n",
              "invalid type: integer `7`, expected a table for `permissions.build`" );
            ( "[permissions.build]\ndescription = 1\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.description`" );
            ( "[permissions.build]\nextends = true\n",
              "invalid type: boolean `true`, expected a string for \
               `permissions.build.extends`" );
            ( "[permissions.build.workspace_roots]\n'/work' = 'yes'\n",
              "invalid type for `permissions.build.workspace_roots./work`, \
               expected a boolean" );
            ( "[permissions.build]\nworkspace_roots = 7\n",
              "invalid type: integer `7`, expected a table for \
               `permissions.build.workspace_roots`" );
            ( "[permissions.build.filesystem]\n'/work' = 'execute'\n",
              "unknown variant `execute` for \
               `permissions.build.filesystem./work`, expected one of `read`, \
               `write`, `deny`" );
            ( "[permissions.build.filesystem.'**']\n'.env' = 'hide'\n",
              "unknown variant `hide` for \
               `permissions.build.filesystem.**..env`, expected one of \
               `read`, `write`, `deny`" );
            ( "[permissions.build.filesystem]\nglob_scan_max_depth = -1\n",
              "invalid type for \
               `permissions.build.filesystem.glob_scan_max_depth`, expected a \
               nonnegative integer" );
            ( "[permissions.build.network]\nenabled = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `permissions.build.network.enabled`" );
            ( "[permissions.build.network]\nproxy_url = 7\n",
              "invalid type: integer `7`, expected a string for \
               `permissions.build.network.proxy_url`" );
            ( "[permissions.build.network]\nmode = 'open'\n",
              "unknown variant `open` for `permissions.build.network.mode`, \
               expected `limited`, `full`" );
            ( "[permissions.build.network.domains]\n'a.test' = 'maybe'\n",
              "unknown variant `maybe` for \
               `permissions.build.network.domains.a.test`, expected one of \
               `allow`, `deny`" );
            ( "[permissions.build.network.unix_sockets]\n'/tmp/x' = 1\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.network.unix_sockets./tmp/x`" );
            ( "[permissions.build.network.mitm]\nversion = 256\n",
              "invalid value: integer `256`, expected u8 for \
               `permissions.build.network.mitm.version`" );
            ( "[permissions.build.network.mitm.hooks.h]\nmethods = ['GET']\n\
               path_prefixes = ['/']\naction = ['a']\n",
              "missing field `host` in \
               permissions.build.network.mitm.hooks.h" );
            ( "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\n\
               methods = 'GET'\npath_prefixes = ['/']\naction = ['a']\n",
              "invalid type: string \"GET\", expected a list of strings for \
               `permissions.build.network.mitm.hooks.h.methods`" );
            ( "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\n\
               methods = ['GET']\npath_prefixes = ['/']\nports = [70000]\n\
               action = ['a']\n",
              "invalid value: integer `70000`, expected u16 for \
               `permissions.build.network.mitm.hooks.h.ports`" );
            ( "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\n\
               methods = ['GET']\npath_prefixes = ['/']\n\
               query = {q = 'x'}\naction = ['a']\n",
              "invalid type for \
               `permissions.build.network.mitm.hooks.h.query.q`, expected a \
               list of strings" );
            ( "[permissions.build.network.mitm.actions.a]\nbogus = 1\n",
              "unknown field `bogus` in \
               permissions.build.network.mitm.actions.a" );
            ( "[permissions.build.network.mitm.actions.a]\n\
               strip_request_headers = 'x-a'\n",
              "invalid type: string \"x-a\", expected a list of strings for \
               `permissions.build.network.mitm.actions.a.strip_request_headers`" );
            ( "[[permissions.build.network.mitm.actions.a.\
               inject_request_headers]]\nname = 7\n",
              "invalid type: integer `7`, expected a string for \
               `permissions.build.network.mitm.actions.a.inject_request_headers.name`" );
            ( "[[permissions.build.network.mitm.actions.a.\
               inject_request_headers]]\nbogus = 1\n",
              "unknown field `bogus` in \
               permissions.build.network.mitm.actions.a.\
               inject_request_headers" );
            ( "[permissions.credentials]\nmask_files = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `permissions.credentials.mask_files`" );
            ( "[permissions.credentials]\nfiles = {path = '/t'}\n",
              "invalid type for `permissions.credentials.files`, expected a \
               list" );
            ( "[permissions.credentials]\nfiles = [{url_prefixes = []}]\n",
              "missing field `path` in permissions.credentials.files" );
            ( "[permissions.credentials]\nfiles = [{path = '/t'}]\n",
              "missing field `url_prefixes` in permissions.credentials.files" );
            ( "[permissions.credentials]\n\
               files = [{path = '/t', url_prefixes = [], bogus = 1}]\n",
              "unknown field `bogus` in permissions.credentials.files" );
            ( "[permissions.build.credentials]\n\
               files = [{path = '/t', extract = 7, url_prefixes = []}]\n",
              "invalid type: integer `7`, expected a string for \
               `permissions.build.credentials.files.extract`" );
            ( "[permissions.filesystem]\ndeny_read = '/secret'\n",
              "invalid type: string \"/secret\", expected a list of strings for \
               `permissions.filesystem.deny_read`" );
            ( "[permissions.filesystem]\ndeny_read = [7]\n",
              "invalid type: integer `7`, expected a string for \
               `permissions.filesystem.deny_read`" );
            (* round 22 mitm payload pin *)
            ("[permissions.build.network.mitm]\nversion = 1\n",
              "unsupported network.mitm.version 1" );
            ("[permissions.build.network.mitm.actions.a]\n",
              "network.mitm.actions.a must define at least one operation" );
            ("[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = []\n",
              "network.mitm.hooks.h.action must not be empty" );
            ("[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nschemes = ['https']\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\n[permissions.build.network.mitm.actions.a]\nstrip_request_headers = ['x-a']\n",
              "scoped MITM hooks require network.mitm.version = 2" );
            ("[permissions.build.network.mitm]\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\n",
              "scoped MITM actions require network.mitm.version = 2" );
            ("[[permissions.build.network.mitm.actions.a.inject_request_headers]]\nname = 'x-b'\nplaceholder = 'dummy'\n",
              "scoped MITM actions require network.mitm.version = 2" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\n",
              "missing field `region` in permissions.build.network.mitm.actions.a.aws_sigv4" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 7\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\n",
              "invalid type: integer `7`, expected a string for \
               `permissions.build.network.mitm.actions.a.aws_sigv4.placeholder_access_key_id`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\nbogus = 1\n",
              "unknown field `bogus` in permissions.build.network.mitm.actions.a.aws_sigv4" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = 'AK'\nsecret_access_key = {file = '/trusted/secret'}\n",
              "invalid type for `permissions.build.network.mitm.actions.a.aws_sigv4.access_key_id`, expected a table with exactly one of `env_var`, `file`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {vault = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\n",
              "unknown variant `vault` for `permissions.build.network.mitm.actions.a.aws_sigv4.access_key_id`, expected one of `env_var`, `file`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 7}\nsecret_access_key = {file = '/trusted/secret'}\n",
              "invalid type for `permissions.build.network.mitm.actions.a.aws_sigv4.access_key_id.env_var`, expected a string" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK', file = '/x'}\nsecret_access_key = {file = '/trusted/secret'}\n",
              "invalid type for `permissions.build.network.mitm.actions.a.aws_sigv4.access_key_id`, expected exactly one of `env_var`, `file`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\nsession_token = {}\n",
              "invalid type for `permissions.build.network.mitm.actions.a.aws_sigv4.session_token`, expected exactly one of `env_var`, `file`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\nport = 70000\n",
              "invalid value: integer `70000`, expected u16 for `permissions.build.network.mitm.actions.a.aws_sigv4.port`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\nmax_body_bytes = -1\n",
              "invalid type for `permissions.build.network.mitm.actions.a.aws_sigv4.max_body_bytes`, expected a nonnegative integer" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a]\naws_sigv4 = 42\n",
              "invalid type: integer `42`, expected a table for \
               `permissions.build.network.mitm.actions.a.aws_sigv4`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\n",
              "missing field `replacements` in permissions.build.network.mitm.actions.a.body_secret_substitution" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nbogus = 1\nreplacements = [{placeholder = 'codex-secret-0123456789abcdef', secret = {env_var = 'S'}}]\n",
              "unknown field `bogus` in permissions.build.network.mitm.actions.a.body_secret_substitution" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = 'x'\n",
              "invalid type for `permissions.build.network.mitm.actions.a.body_secret_substitution.replacements`, expected a list" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 'p'}]\n",
              "missing field `secret` in permissions.build.network.mitm.actions.a.body_secret_substitution.replacements" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 7, secret = {env_var = 'S'}}]\n",
              "invalid type: integer `7`, expected a string for \
               `permissions.build.network.mitm.actions.a.body_secret_substitution.replacements.placeholder`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 'p', secret = {env_var = 'S'}, bogus = 1}]\n",
              "unknown field `bogus` in permissions.build.network.mitm.actions.a.body_secret_substitution.replacements" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 'p', secret = {file = 7}}]\n",
              "invalid type for `permissions.build.network.mitm.actions.a.body_secret_substitution.replacements.secret.file`, expected a string" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nport = -1\nreplacements = [{placeholder = 'codex-secret-0123456789abcdef', secret = {env_var = 'S'}}]\n",
              "invalid value: integer `-1`, expected u16 for `permissions.build.network.mitm.actions.a.body_secret_substitution.port`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.actions.a]\nbody_secret_substitution = 42\n",
              "invalid type: integer `42`, expected a table for \
               `permissions.build.network.mitm.actions.a.body_secret_substitution`" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a', 'b']\n[permissions.build.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\n[permissions.build.network.mitm.actions.b.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\n",
              "network.mitm.hooks.h must select at most one AWS signing action" );
            ("[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a', 'b']\n[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 'codex-secret-0123456789abcdef', secret = {env_var = 'S'}}]\n[permissions.build.network.mitm.actions.b.body_secret_substitution]\nreplacements = [{placeholder = 'codex-secret-0123456789abcdef', secret = {env_var = 'S'}}]\n",
              "network.mitm.hooks.h must select at most one body substitution action" );
          ]
     && List.for_all valid
          [
            "[permissions.build]\ndescription = 'b'\nextends = ':workspace'\n\
             future_field = 1\n[permissions.build.workspace_roots]\n\
             '/work' = true\n'/old' = false\n\
             [permissions.build.filesystem]\nglob_scan_max_depth = 0\n\
             '/work' = 'write'\n'/secret' = 'none'\n\
             [permissions.build.filesystem.'**']\n'.env' = 'deny'\n\
             [permissions.build.network]\nenabled = true\nmode = 'limited'\n\
             future_network = true\n[permissions.build.network.domains]\n\
             'a.test' = 'allow'\n[permissions.build.credentials]\n\
             mask_files = true\nfuture_setting = true\n\
             files = [{path = '/t', extract = '(.*)', \
             url_prefixes = ['https://a.example/']}]\n";
            "[permissions.build.network.mitm]\nversion = 2\n\
             [permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\n\
             methods = ['GET']\npath_prefixes = ['/']\nports = [443]\n\
             schemes = ['https']\nquery = {q = ['x']}\naction = ['a']\n\
             [permissions.build.network.mitm.actions.a]\n\
             strip_request_headers = ['x-a']\n\
             [[permissions.build.network.mitm.actions.a.\
             inject_request_headers]]\nname = 'x-b'\nsecret_env_var = 'S'\n";
            "[permissions.filesystem]\ndeny_read = ['/secret']\n\
             future_constraint = true\n";
            "[permissions.build.network.mitm]\nversion = 2\n[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nschemes = ['https']\nports = [443]\nmethods = ['PUT']\npath_prefixes = ['/']\naction = ['sign', 'body']\n[permissions.build.network.mitm.actions.sign.aws_sigv4]\nplaceholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\nservice = 's3'\naccess_key_id = {env_var = 'AK'}\nsecret_access_key = {file = '/trusted/secret'}\nsession_token = {env_var = 'TOK'}\nport = 443\nmax_body_bytes = 1024\n[permissions.build.network.mitm.actions.body.body_secret_substitution]\nport = 443\nmax_body_bytes = 1024\nreplacements = [{placeholder = 'codex-secret-0123456789abcdef', secret = {env_var = 'S'}}]\n";
            "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\n[permissions.build.network.mitm.actions.a]\nstrip_request_headers = ['x-a']\n";
          ]
     (* round 26: present-field errors beat missing-required in
        the typed validator (otel exporter, gateway/config_server,
        hooks, mcp command matcher, header injections, credential
        files, mitm payloads/hooks, provider auth/credential
        export/gateway_oauth, granular, remote sandbox, app tool
        result source) *)
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "[otel.exporter.otlp-http]\nprotocol = 'xml'\n",
              "unknown variant `xml` for \
               `otel.exporter.otlp-http.protocol`, expected `binary`, \
               `json`" );
            ( "[otel.exporter.otlp-http]\nprotocol = 'binary'\n\
               headers = {auth = 1}\n",
              "invalid type for \
               `otel.exporter.otlp-http.headers.auth`, expected a string"
            );
            ( "[otel.exporter.otlp-http]\nendpoint = 'https://x'\n\
               tls = {ca-certificate = 1}\n",
              "invalid type: integer `1`, expected a string for \
               `otel.exporter.otlp-http.tls.ca-certificate`" );
            ( "[otel.exporter.otlp-http]\n",
              "missing field `endpoint` in `otel.exporter.otlp-http`" );
            ( "[gateway]\nname = 1\n",
              "invalid type: integer `1`, expected a string for `gateway.name`" );
            ( "[gateway]\nrequires_openai_auth = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `gateway.requires_openai_auth`" );
            ( "[gateway]\nauth = 1\n",
              "invalid type: integer `1`, expected struct GatewayAuth" );
            ( "[config_server]\noauth = 1\n",
              "invalid type: integer `1`, expected OAuth settings with both \
               authorization_url and token_url (and client_id), or \
               neither endpoint for discovery" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               timeout = -1\n",
              "invalid type for `hooks.PreToolUse.hooks.timeout`, \
               expected a nonnegative integer" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'mcp_tool'\n\
               tool = 't'\ninput = 1\n",
              "invalid type: integer `1`, expected a table for \
               `hooks.PreToolUse.hooks.input`" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'mcp_tool'\n\
               server = 's'\nonFailure = 'bogus'\n",
              "unknown variant `bogus` for \
               `hooks.PreToolUse.hooks.onFailure`, expected one of \
               `continue`, `block`" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               commandWindows = 'a'\ncommand_windows = 'b'\n",
              "duplicate field `commandWindows` in \
               hooks.PreToolUse.hooks" );
            ( "[mcp_servers.docs.identity.command]\n\
               args = [{match = 'exact'}]\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\nexecutable = 1\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[network_proxy]\nheader_injections = \
               [{methods = 'GET', path_prefixes = [], headers = {}}]\n",
              "invalid type: string \"GET\", expected a list of strings for \
               `network_proxy.header_injections.methods`" );
            ( "[network_proxy]\nheader_injections = \
               [{host = 'a.test', path_prefixes = [], \
               headers = {x = 1}}]\n",
              "invalid type for \
               `network_proxy.header_injections.headers.x`, expected a \
               string" );
            ( "[network_proxy]\nheader_injections = [{host = 1, \
               methods = [], path_prefixes = []}]\n",
              "invalid type: integer `1`, expected a string for \
               `network_proxy.header_injections.host`" );
            ( "[network_proxy]\nheader_injections = [{}]\n",
              "missing field `host` in network_proxy.header_injections" );
            ( "[permissions.credentials]\nfiles = [{extract = 1}]\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.credentials.files.extract`" );
            ( "[permissions.credentials]\nfiles = [{path = 1}]\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.credentials.files.path`" );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.aws_sigv4]\n\
               placeholder_access_key_id = 'M'\nport = 70000\n",
              "invalid value: integer `70000`, expected u16 for \
               `permissions.build.network.mitm.actions.a.aws_sigv4.port`"
            );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.\
               body_secret_substitution]\nmax_body_bytes = -1\n",
              "invalid type for \
               `permissions.build.network.mitm.actions.a.\
               body_secret_substitution.max_body_bytes`, expected a \
               nonnegative integer" );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.\
               body_secret_substitution]\n\
               replacements = [{secret = {env_var = 7}}]\n",
              "invalid type for \
               `permissions.build.network.mitm.actions.a.\
               body_secret_substitution.replacements.secret.env_var`, \
               expected a string" );
            ( "[permissions.build.network.mitm.hooks.h]\n\
               methods = ['GET']\npath_prefixes = ['/']\n\
               action = ['a']\nquery = {q = 'x'}\n",
              "invalid type for \
               `permissions.build.network.mitm.hooks.h.query.q`, \
               expected a list of strings" );
            ( "[model_providers.p.auth]\nargs = 'x'\n",
              "invalid type: string \"x\", expected a list of strings for \
               `model_providers.p.auth.args`" );
            ( "[model_providers.p.aws.credential_export]\n\
               timeout_ms = 0\n",
              "invalid type for \
               `model_providers.p.aws.credential_export.timeout_ms`, \
               expected a nonzero integer" );
            ( "[model_providers.p.gateway_oauth]\nredirect_port = 70000\n",
              "invalid value: integer `70000`, expected u16 for \
               `model_providers.p.gateway_oauth.redirect_port`" );
            ( "[model_providers.p.gateway_oauth]\n\
               authorization_url = 'https://a'\n\
               token_url = 'https://t'\nscopes = 'x'\n",
              "invalid type: string \"x\", expected a list of strings for \
               `model_providers.p.gateway_oauth.scopes`" );
            ( "allowed_approval_policies = [{granular = \
               {rules = true, skill_approval = 'x'}}]\n",
              "invalid type: string \"x\", expected a boolean for \
               `granular.skill_approval`" );
            ( "allowed_approval_policies = [{granular = \
               {sandbox_approval = true, rules = true, \
               request_permissions = 1}}]\n",
              "invalid type: integer `1`, expected a boolean for \
               `granular.request_permissions`" );
            ( "remote_sandbox_config = [{allowed_sandbox_modes = \
               ['bogus']}]\n",
              "unknown variant `bogus` for `allowed_sandbox_modes`" );
            ( "remote_sandbox_config = [{hostname_patterns = 'x'}]\n",
              "invalid type: string \"x\", expected a sequence for \
               `hostname_patterns`" );
            ( "remote_sandbox_config = [{}]\n",
              "missing field `hostname_patterns` in \
               remote_sandbox_config" );
            ( "[apps.a.tools.t.analytics_result_source]\n\
               format = 'bogus'\n",
              "unknown variant `bogus` for \
               `analytics_result_source.format`, expected \
               `detailed_message_search_v1`" );
          ]
     (* round 27: present-field errors follow document order in the
        typed validator (serde derive over preserve_order TOML);
        deny_unknown_fields errors at its own position, flattened
        fields (hooks events, permission profiles) after direct
        fields, custom-Deserialize semantic tails last.  Each pair
        swaps two ill-typed fields and pins the first in the
        document. *)
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "allow_appshots = 'yes'\nnetwork_proxy = {}\n\
               experimental_network = {}\n",
              "invalid type: string \"yes\", expected a boolean for `allow_appshots`" );
            ( "network_proxy = {}\nexperimental_network = {}\n\
               allow_appshots = 'yes'\n",
              "duplicate field `network` in requirements.toml \
               (network_proxy / experimental_network)" );
            ( "network_proxy = {enabled = 'yes'}\n\
               experimental_network = {}\n",
              "invalid type: string \"yes\", expected a boolean for \
               `network_proxy.enabled`" );
            ( "network_proxy = {}\n\
               experimental_network = {enabled = 'yes'}\n",
              "duplicate field `network` in requirements.toml \
               (network_proxy / experimental_network)" );
            ( "[features]\nx = 'y'\n[feature_requirements]\n",
              "invalid type: string \"y\", expected a boolean for `features.x`" );
            ( "features = {}\nfeature_requirements = {}\n\
               allow_appshots = 'yes'\n",
              "duplicate field `features` in requirements.toml" );
            ( "allowed_approval_policies = [{granular = {rules = 'x', \
               sandbox_approval = 'y', mcp_elicitations = true}}]\n",
              "invalid type: string \"x\", expected a boolean for `granular.rules`" );
            ( "allowed_approval_policies = [{granular = \
               {sandbox_approval = 'y', rules = 'x', \
               mcp_elicitations = true}}]\n",
              "invalid type: string \"y\", expected a boolean for \
               `granular.sandbox_approval`" );
            ( "[auto_review]\nrequired_on_models = 'x'\nignore_rules = 'y'\n",
              "invalid type: string \"x\", expected a list of strings for \
               `auto_review.required_on_models`" );
            ( "[auto_review]\nignore_rules = 'y'\nrequired_on_models = 'x'\n",
              "invalid type: string \"y\", expected a list of strings for \
               `auto_review.ignore_rules`" );
            ( "remote_sandbox_config = [{allowed_sandbox_modes = \
               ['bogus'], hostname_patterns = 'x'}]\n",
              "unknown variant `bogus` for `allowed_sandbox_modes`" );
            ( "remote_sandbox_config = [{hostname_patterns = 'x', \
               allowed_sandbox_modes = ['bogus']}]\n",
              "invalid type: string \"x\", expected a sequence for \
               `hostname_patterns`" );
            ( "[application]\nbogus = 1\n[application.network]\n\
               enabled = 'yes'\n",
              "unknown field `bogus` in application" );
            ( "[application.network]\nenabled = 'yes'\n[application]\n\
               bogus = 1\n",
              "invalid type: string \"yes\", expected a boolean for \
               `application.network.enabled`" );
            ( "[application.network]\nbogus = 1\nenabled = 'yes'\n",
              "unknown field `bogus` in application.network" );
            ( "[application.network]\nenabled = 'yes'\nbogus = 1\n",
              "invalid type: string \"yes\", expected a boolean for \
               `application.network.enabled`" );
            ( "[application.network]\nenabled = 'yes'\n\
               domains = {'a.test' = 'bogus'}\n",
              "invalid type: string \"yes\", expected a boolean for \
               `application.network.enabled`" );
            ( "[application.network]\ndomains = {'a.test' = 'bogus'}\n\
               enabled = 'yes'\n",
              "unknown variant `bogus` for \
               `application.network.domains.a.test`, expected `allow` or \
               `deny`" );
            ( "[application.network]\ndomains = {'a..test' = 'bogus'}\n",
              "unknown variant `bogus` for \
               `application.network.domains.a..test`, expected `allow` or \
               `deny`" );
            ( "[application.network]\ndomains = {'B.test' = 'allow', \
               'a.test' = 'allow', 'b.test.' = 'deny', 'A.TEST' = 'deny'}\n",
              "duplicate application.network domain after normalization: \
               \"a.test\"" );
            ( "[application.storage]\nbogus = 1\n\
               default_project_parent = 1\n",
              "unknown field `bogus` in application.storage" );
            ( "[application.storage]\ndefault_project_parent = 1\n\
               bogus = 1\n",
              "invalid type: integer `1`, expected a string for \
               `application.storage.default_project_parent`" );
            ( "application = {storage = 1}\n",
              "invalid type: integer `1`, expected a table for `application.storage`" );
            ( "[browser_use]\nallow_webmcp = 'x'\n\
               allow_history_access = 'y'\n",
              "invalid type: string \"x\", expected a boolean for \
               `browser_use.allow_webmcp`" );
            ( "[browser_use]\nallow_history_access = 'y'\n\
               allow_webmcp = 'x'\n",
              "invalid type: string \"y\", expected a boolean for \
               `browser_use.allow_history_access`" );
            ( "[browser_use.extension]\nrequest_headers = 'x'\n\
               [browser_use]\nallow_webmcp = 'x'\n",
              "invalid type for `browser_use.extension.request_headers`" );
            ( "[browser_use]\nallow_webmcp = 'x'\n\
               [browser_use.extension]\nrequest_headers = 'x'\n",
              "invalid type: string \"x\", expected a boolean for \
               `browser_use.allow_webmcp`" );
            ( "[browser_use]\ndefault_origin_policy = {access = 'bogus'}\n\
               origins = {'https://a.test' = {access = 'bogus2'}}\n",
              "unknown variant `bogus` for \
               `browser_use.default_origin_policy.access`, expected \
               `allow` or `deny`" );
            ( "[browser_use]\norigins = {'https://a.test' = \
               {access = 'bogus2'}}\n\
               default_origin_policy = {access = 'bogus'}\n",
              "unknown variant `bogus2` for \
               `browser_use.origins.https://a.test.access`, expected \
               `allow` or `deny`" );
            ( "[computer_use]\nallow_locked_computer_use = 'x'\n\
               default_app_access = 'bogus'\n",
              "invalid type: string \"x\", expected a boolean for \
               `computer_use.allow_locked_computer_use`" );
            ( "[computer_use]\ndefault_app_access = 'bogus'\n\
               allow_locked_computer_use = 'x'\n",
              "unknown variant `bogus` for \
               `computer_use.default_app_access`, expected `allow` or \
               `deny`" );
            ( "[computer_use.windows]\naumids = {a = 'bogus'}\nexes = 'x'\n",
              "unknown variant `bogus` for \
               `computer_use.windows.aumids.a`, expected `allow` or `deny`" );
            ( "[computer_use.windows]\nexes = 'x'\naumids = {a = 'bogus'}\n",
              "invalid type for `computer_use.windows.exes`" );
            ( "[apps.a]\nenabled = 'x'\n[apps.a.tools.t]\n\
               approval_mode = 'bogus'\n",
              "invalid type: string \"x\", expected a boolean for `apps.a.enabled`" );
            ( "[apps.a.tools.t]\napproval_mode = 'bogus'\n[apps.a]\n\
               enabled = 'x'\n",
              "unknown variant `bogus`, expected one of `auto`, `prompt`, \
               `writes`, `approve`" );
            ( "[apps.a.tools.t]\napproval_mode = 'bogus'\n\
               analytics_result_source = {format = 'bogus2', type = 'x'}\n",
              "unknown variant `bogus`, expected one of `auto`, `prompt`, \
               `writes`, `approve`" );
            ( "[apps.a.tools.t]\n\
               analytics_result_source = {format = 'bogus2', type = 'x'}\n\
               approval_mode = 'bogus'\n",
              "unknown variant `bogus2` for \
               `analytics_result_source.format`, expected \
               `detailed_message_search_v1`" );
            ( "[apps.a.tools.t]\n\
               analytics_result_source = {bogus = 1, format = 'bogus'}\n",
              "unknown field `bogus` in analytics_result_source" );
            ( "[apps.a.tools.t]\n\
               analytics_result_source = {format = 'bogus', bogus = 1}\n",
              "unknown variant `bogus` for \
               `analytics_result_source.format`, expected \
               `detailed_message_search_v1`" );
            ( "[apps.a.tools.t]\nanalytics_result_source = \
               {format = 'detailed_message_search_v1', type = 1}\n",
              "invalid type: integer `1`, expected a string for \
               `analytics_result_source.type`" );
            ( "[apps.a.tools.t]\n\
               analytics_result_source = {format = 1, type = 'x'}\n",
              "invalid type for `analytics_result_source.format`, expected \
               a string" );
            ( "[windows]\nallow_mxc = 'x'\n\
               allowed_sandbox_implementations = ['bogus']\n",
              "invalid type: string \"x\", expected a boolean for `windows.allow_mxc`" );
            ( "[windows]\nallowed_sandbox_implementations = ['bogus']\n\
               allow_mxc = 'x'\n",
              "unknown variant `bogus` for \
               `windows.allowed_sandbox_implementations`" );
            ( "[models.new_thread]\nmodel = 1\nservice_tier = 2\n",
              "invalid type: integer `1`, expected a string for \
               `models.new_thread.model`" );
            ( "[models.new_thread]\nservice_tier = 2\nmodel = 1\n",
              "invalid type: integer `2`, expected a string for \
               `models.new_thread.service_tier`" );
            ( "[marketplaces]\nbogus = 1\n\
               restrict_to_allowed_sources = 'x'\n",
              "unknown field `bogus` in marketplaces" );
            ( "[marketplaces]\nrestrict_to_allowed_sources = 'x'\n\
               bogus = 1\n",
              "invalid type: string \"x\", expected a boolean for \
               `marketplaces.restrict_to_allowed_sources`" );
            ( "[marketplaces.allowed_sources.s]\nbogus = 1\n\
               source = 'bogus'\n",
              "unknown field `bogus` in marketplaces.allowed_sources" );
            ( "[marketplaces.allowed_sources.s]\nsource = 'bogus'\n\
               bogus = 1\n",
              "unknown variant `bogus` for \
               `marketplaces.allowed_sources.s.source`, expected `git`, \
               `host_pattern`, `local`" );
            ( "[marketplaces.allowed_sources.s]\nurl = 1\nref = 2\n",
              "invalid type: integer `1`, expected a string for \
               `marketplaces.allowed_sources.s.url`" );
            ( "[marketplaces.allowed_sources.s]\nref = 2\nurl = 1\n",
              "invalid type: integer `2`, expected a string for \
               `marketplaces.allowed_sources.s.ref`" );
            ( "[otel]\nbogus = 1\nheaders_helper = 1\n",
              "unknown field `bogus` in otel" );
            ( "[otel]\nheaders_helper = 1\nbogus = 1\n",
              "invalid type: integer `1`, expected a string for `otel.headers_helper`" );
            ( "[otel]\nenvironment = 1\nheaders_helper = 2\n",
              "invalid type: integer `1`, expected a string for `otel.environment`" );
            ( "[otel]\nheaders_helper = 2\nenvironment = 1\n",
              "invalid type: integer `2`, expected a string for `otel.headers_helper`" );
            ( "[otel]\nexporter = 'bogus'\nlog_user_prompt = 'x'\n",
              "unknown variant `bogus` for `otel.exporter`, expected \
               `none`, `gateway`, `statsig`, `otlp-http` or `otlp-grpc`" );
            ( "[otel]\nlog_user_prompt = 'x'\nexporter = 'bogus'\n",
              "invalid type: string \"x\", expected a boolean for \
               `otel.log_user_prompt`" );
            ( "[otel.exporter.otlp-http]\nprotocol = 'xml'\nendpoint = 1\n",
              "unknown variant `xml` for \
               `otel.exporter.otlp-http.protocol`, expected `binary`, \
               `json`" );
            ( "[otel.exporter.otlp-http]\nendpoint = 1\nprotocol = 'xml'\n",
              "invalid type for `otel.exporter.otlp-http.endpoint`, \
               expected a string" );
            ( "[otel.exporter.otlp-http]\nendpoint = 'https://x'\n\
               protocol = 'binary'\n\
               tls = {client-certificate = 2, ca-certificate = 1}\n",
              "invalid type: integer `2`, expected a string for \
               `otel.exporter.otlp-http.tls.client-certificate`" );
            ( "[gateway]\nbogus = 1\nname = 1\n",
              "unknown field `bogus`, expected `name`, `base_url`, \
               `requires_openai_auth` or `auth`" );
            ( "[gateway]\nname = 1\nbogus = 1\n",
              "invalid type: integer `1`, expected a string for `gateway.name`" );
            ( "[gateway]\nrequires_openai_auth = 'x'\nname = 1\n",
              "invalid type: string \"x\", expected a boolean for \
               `gateway.requires_openai_auth`" );
            ( "[gateway]\nbase_url = 1\nname = 2\n",
              "invalid type: integer `1`, expected a string for key `base_url`" );
            ( "[gateway]\nname = 2\nbase_url = 1\n",
              "invalid type: integer `2`, expected a string for `gateway.name`" );
            ( "[[hooks.PreToolUse]]\nmatcher = 1\n[hooks]\n\
               managed_dir = 1\n",
              "invalid type: integer `1`, expected a string for `hooks.managed_dir`" );
            ( "[[hooks.Stop]]\nmatcher = 1\n[[hooks.PreToolUse]]\n\
               matcher = 2\n",
              "invalid type: integer `1`, expected a string for `hooks.Stop.matcher`" );
            ( "[[hooks.PreToolUse]]\nmatcher = 2\n[[hooks.Stop]]\n\
               matcher = 1\n",
              "invalid type: integer `2`, expected a string for \
               `hooks.PreToolUse.matcher`" );
            ( "[hooks]\nwindows_managed_dir = 1\nmanaged_dir = 2\n",
              "invalid type: integer `1`, expected a string for \
               `hooks.windows_managed_dir`" );
            ( "[[hooks.PreToolUse]]\nmatcher = 1\n\
               hooks = [{type = 'command', command = 'x', timeout = -1}]\n",
              "invalid type: integer `1`, expected a string for \
               `hooks.PreToolUse.matcher`" );
            ( "[[hooks.PreToolUse]]\n\
               hooks = [{type = 'command', command = 'x', timeout = -1}]\n\
               matcher = 1\n",
              "invalid type for `hooks.PreToolUse.hooks.timeout`, expected \
               a nonnegative integer" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\nstatusMessage = 1\ntimeout = -1\n",
              "invalid type: integer `1`, expected a string for \
               `hooks.PreToolUse.hooks.statusMessage`" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\ntimeout = -1\nstatusMessage = 1\n",
              "invalid type for `hooks.PreToolUse.hooks.timeout`, expected \
               a nonnegative integer" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\ncommandWindows = 1\ncommand_windows = 'b'\n",
              "invalid type: integer `1`, expected a string for \
               `hooks.PreToolUse.hooks.commandWindows`" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\ncommandWindows = 'a'\ncommand_windows = 1\n",
              "duplicate field `commandWindows` in hooks.PreToolUse.hooks" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\ncommand_windows = 1\ncommandWindows = 'a'\n",
              "invalid type: integer `1`, expected a string for \
               `hooks.PreToolUse.hooks.command_windows`" );
            ( "[mcp_servers.docs.identity]\n\
               url = {match = 'exact', bogus = 1, value = 1}\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n\
               url = {match = 'exact', value = 1, bogus = 1}\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\nbogus = 1\n\
               executable = 1\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\nexecutable = 1\n\
               bogus = 1\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\n\
               args = [{match = 'exact', value = 1}]\nexecutable = 1\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[rules]\nprefix_rules = [{decision = 'bogus', \
               canonical_matching = 'x', pattern = []}]\n",
              "unknown variant `bogus` for `rules.prefix_rules.decision`, \
               expected `allow`, `prompt`, `prompt-user`, `forbidden`" );
            ( "[rules]\nprefix_rules = [{canonical_matching = 'x', \
               decision = 'bogus', pattern = []}]\n",
              "invalid type: string \"x\", expected a boolean for \
               `rules.prefix_rules.canonical_matching`" );
            ( "[rules]\nprefix_rules = [{pattern = [{any_of = 'x', \
               token = 1}]}]\n",
              "invalid type: string \"x\", expected a list of strings for \
               `rules.prefix_rules.pattern.any_of`" );
            ( "[rules]\nprefix_rules = [{pattern = [{token = 1, \
               any_of = 'x'}]}]\n",
              "invalid type: integer `1`, expected a string for \
               `rules.prefix_rules.pattern.token`" );
            ( "[network_proxy]\nhttp_port = 70000\nenabled = 'yes'\n",
              "invalid value: integer `70000`, expected u16 for \
               `network_proxy.http_port`" );
            ( "[network_proxy]\nenabled = 'yes'\nhttp_port = 70000\n",
              "invalid type: string \"yes\", expected a boolean for \
               `network_proxy.enabled`" );
            ( "[network_proxy]\ndomains = {'a.test' = 'bogus'}\n\
               enabled = 'yes'\n",
              "unknown variant `bogus` for `network_proxy.domains.a.test`, \
               expected one of `allow`, `deny`" );
            ( "[network_proxy]\ndomains = {'a.test' = 'allow'}\n\
               allowed_domains = ['a.test']\n\
               header_injections = [{host = 1, methods = [], \
               path_prefixes = [], headers = {}}]\n",
              "invalid type: integer `1`, expected a string for \
               `network_proxy.header_injections.host`" );
            ( "[network_proxy]\nheader_injections = [{methods = 'GET', \
               host = 1, path_prefixes = [], headers = {}}]\n",
              "invalid type: string \"GET\", expected a list of strings for \
               `network_proxy.header_injections.methods`" );
            ( "[network_proxy]\nsocks_port = 70000\n\
               unix_sockets = {'/tmp/x' = 'allow'}\n\
               allow_unix_sockets = ['/tmp/x']\n",
              "invalid value: integer `70000`, expected u16 for \
               `network_proxy.socks_port`" );
            ( "[permissions.credentials]\nfiles = 'x'\nmask_files = 'yes'\n",
              "invalid type for `permissions.credentials.files`, expected \
               a list" );
            ( "[permissions.credentials]\nmask_files = 'yes'\nfiles = 'x'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `permissions.credentials.mask_files`" );
            ( "[permissions.credentials]\n\
               files = [{bogus = 1, path = 1, url_prefixes = []}]\n",
              "unknown field `bogus` in permissions.credentials.files" );
            ( "[permissions.credentials]\n\
               files = [{path = 1, bogus = 1, url_prefixes = []}]\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.credentials.files.path`" );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.aws_sigv4]\n\
               region = 1\nplaceholder_access_key_id = 2\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.network.mitm.actions.a.aws_sigv4.region`" );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.aws_sigv4]\n\
               bogus = 1\nport = 70000\n",
              "unknown field `bogus` in \
               permissions.build.network.mitm.actions.a.aws_sigv4" );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.aws_sigv4]\n\
               port = 70000\nbogus = 1\n",
              "invalid value: integer `70000`, expected u16 for \
               `permissions.build.network.mitm.actions.a.aws_sigv4.port`" );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.\
               body_secret_substitution]\nport = 70000\n\
               replacements = 'x'\n",
              "invalid value: integer `70000`, expected u16 for \
               `permissions.build.network.mitm.actions.a.\
               body_secret_substitution.port`" );
            ( "[permissions.build.network.mitm]\nversion = 2\n\
               [permissions.build.network.mitm.actions.a.\
               body_secret_substitution]\n\
               replacements = [{bogus = 1, placeholder = 1, \
               secret = {env_var = 'S'}}]\n",
              "unknown field `bogus` in \
               permissions.build.network.mitm.actions.a.\
               body_secret_substitution.replacements" );
            ( "[permissions.build.network.mitm.hooks.h]\nhost = 1\n\
               methods = []\npath_prefixes = []\naction = ['a']\n\
               [permissions.build.network.mitm]\nversion = 300\n\
               [permissions.build.network.mitm.actions.a]\n\
               strip_request_headers = ['x']\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.network.mitm.hooks.h.host`" );
            ( "[permissions.build.network.mitm]\nversion = 300\n\
               [permissions.build.network.mitm.hooks.h]\nhost = 1\n\
               methods = []\npath_prefixes = []\naction = ['a']\n",
              "invalid value: integer `300`, expected u8 for \
               `permissions.build.network.mitm.version`" );
            ( "[permissions.build.network.mitm.hooks.h]\nschemes = 'x'\n\
               host = 1\nmethods = []\npath_prefixes = []\naction = ['a']\n",
              "invalid type: string \"x\", expected a list of strings for \
               `permissions.build.network.mitm.hooks.h.schemes`" );
            ( "[permissions.build.network.mitm.actions.a]\n\
               strip_request_headers = 'x'\naws_sigv4 = 42\n",
              "invalid type: string \"x\", expected a list of strings for \
               `permissions.build.network.mitm.actions.a.strip_request_headers`" );
            ( "[[permissions.build.network.mitm.actions.a.\
               inject_request_headers]]\nplaceholder = 1\nname = 2\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.network.mitm.actions.a.inject_request_headers.placeholder`" );
            ( "[permissions.build.network]\nmode = 'bogus'\n\
               enabled = 'yes'\n",
              "unknown variant `bogus` for \
               `permissions.build.network.mode`, expected `limited`, \
               `full`" );
            ( "[permissions.build.network]\nenabled = 'yes'\n\
               mode = 'bogus'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `permissions.build.network.enabled`" );
            ( "[permissions.build.network]\nproxy_url = 1\n\
               domains = {'a.test' = 'bogus'}\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.network.proxy_url`" );
            ( "[permissions.build]\nextends = 1\ndescription = 2\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.extends`" );
            ( "[permissions.build]\nworkspace_roots = {'/w' = 'x'}\n\
               filesystem = {'/w' = 'bogus'}\n",
              "invalid type for \
               `permissions.build.workspace_roots./w`, expected a boolean" );
            ( "[permissions.build]\nfilesystem = {'/w' = 'bogus'}\n\
               workspace_roots = {'/w' = 'x'}\n",
              "unknown variant `bogus` for \
               `permissions.build.filesystem./w`, expected one of `read`, \
               `write`, `deny`" );
            ( "[permissions.build]\ndescription = 1\n\
               [permissions.network]\nenabled = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `permissions.network.enabled`" );
            ( "[permissions.build]\ndescription = 1\n\
               [permissions.filesystem]\ndescription = 'x'\n",
              "`permissions.filesystem` is reserved for requirements-level \
               filesystem constraints and cannot define a profile" );
            ( "[permissions.filesystem]\ndescription = 'x'\n\
               deny_read = 'x'\n",
              "invalid type: string \"x\", expected a list of strings for \
               `permissions.filesystem.deny_read`" );
            ( "[permissions.network]\ndescription = 'x'\nenabled = 'yes'\n",
              "`permissions.network` in requirements.toml is reserved for \
               shared network constraints; rename the managed profile \
               (for example, to `network-access`) and update \
               `default_permissions`, `allowed_permission_profiles`, and \
               `extends`; check saved session profile references. \
               Profiles named `network` in config.toml remain valid" );
            ( "permissions = {network = 1}\n",
              "invalid type: integer `1`, expected a table for `permissions.network`" );
            ( "[permissions.build]\ndescription = 1\n\
               [permissions.alpha]\ndescription = 2\n",
              "invalid type: integer `1`, expected a string for \
               `permissions.build.description`" );
            ( "[permissions.alpha]\ndescription = 2\n\
               [permissions.build]\ndescription = 1\n",
              "invalid type: integer `2`, expected a string for \
               `permissions.alpha.description`" );
            ( "[model_providers.p.gateway_oauth.credential_export]\n\
               timeout_ms = 0\ncommand = 1\n",
              "invalid type for \
               `model_providers.p.gateway_oauth.credential_export.\
               timeout_ms`, expected a nonzero integer" );
            ( "[model_providers.p.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               delivery = {kind = 'header', bogus = 1, name = 1}\n",
              "unknown field `bogus` in \
               model_providers.p.gateway_oauth.delivery" );
            ( "[model_providers.p.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               delivery = {kind = 'header', name = 1, bogus = 1}\n",
              "invalid type: integer `1`, expected a string for \
               `model_providers.p.gateway_oauth.delivery.name`" );
            ( "[model_providers.p.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               delivery = {kind = 'cookie', name = 1}\n",
              "invalid type: integer `1`, expected a string for \
               `model_providers.p.gateway_oauth.delivery.name`" );
            ( "[model_providers.p.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               openai_delivery = {bogus = 1, kind = 'cookie', name = 's'}\n",
              "unknown field `bogus` in \
               model_providers.p.gateway_oauth.openai_delivery" );
            ( "[model_providers.p.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               openai_delivery = {kind = 'cookie', bogus = 1, name = 's'}\n",
              "unknown variant `cookie` for \
               `model_providers.p.gateway_oauth.openai_delivery.kind`, \
               expected `header`" );
            ( "[model_providers.p.gateway_oauth]\nscopes = 'x'\n\
               redirect_port = 70000\n",
              "invalid type: string \"x\", expected a list of strings for \
               `model_providers.p.gateway_oauth.scopes`" );
            ( "[model_providers.p.gateway_oauth]\nredirect_port = 70000\n\
               scopes = 'x'\n",
              "invalid value: integer `70000`, expected u16 for \
               `model_providers.p.gateway_oauth.redirect_port`" );
            ( "[model_providers.p]\nbase_url = 1\nname = 2\n",
              "invalid type: integer `1`, expected a string for \
               `model_providers.p.base_url`" );
            ( "[model_providers.p]\nwire_api = 'bogus'\n\
               requires_openai_auth = 'x'\n",
              "unknown variant `bogus` for \
               `model_providers.p.wire_api`, expected `responses`" );
            ( "[model_providers.p]\nrequires_openai_auth = 'x'\n\
               wire_api = 'bogus'\n",
              "invalid type: string \"x\", expected a boolean for \
               `model_providers.p.requires_openai_auth`" );
            ( "[model_providers.p.auth]\ntimeout_ms = 0\nargs = 'x'\n",
              "invalid type for `model_providers.p.auth.timeout_ms`, \
               expected a nonzero integer" );
            ( "[model_providers.p.aws]\nregion = 1\nprofile = 2\n",
              "invalid type: integer `1`, expected a string for \
               `model_providers.p.aws.region`" );
            ( "[model_providers.p.capabilities]\n\
               remote_compaction = 'bogus'\ncyber_access_programs = 'x'\n",
              "unknown variant `bogus` for \
               `model_providers.p.capabilities.remote_compaction`, \
               expected `unsupported`, `v2`" );
            ( "[model_providers.p]\nhttp_headers = {a = 1}\n\
               query_params = {b = 2}\n",
              "invalid type for `model_providers.p.http_headers.a`, \
               expected a string" );
          ]);
  check "deserialize_allow_appshots"
    (get [ "allow_appshots" ] "allow_appshots = true\n"
     = Some (T.Boolean true)
    && not (empty "allow_appshots = true\n")
    && invalid_exact "allow_appshots = 'yes'\n"
         "invalid type: string \"yes\", expected a boolean for `allow_appshots`");
  check "filesystem_requirements_table_cannot_define_a_permission_profile"
    (List.for_all
       (fun field ->
         invalid_exact
           ("[permissions.filesystem]\n" ^ field ^ "\n")
           "`permissions.filesystem` is reserved for requirements-level \
            filesystem constraints and cannot define a profile")
       [ "extends = ':workspace'"; "credentials = {}" ]
     && valid "[permissions.filesystem]\ndeny_read = ['/home/alice/.ssh']\n"
     (* round 23: fact-independent from_input text validity in the
        typed validator; relative spellings stay valid here and
        resolve against layer facts during composition *)
     && List.for_all
          (fun (src, message) -> invalid_exact src message)
          [
            ( "[permissions.filesystem]\ndeny_read = ['/a/b]c']\n",
              "unsupported configuration path \"/a/b]c\" using POSIX path \
               syntax" );
            ( "[permissions.filesystem]\ndeny_read = ['/a/{x}']\n",
              "unsupported configuration path \"/a/{x}\" using POSIX path \
               syntax" );
            ( "[permissions.filesystem]\ndeny_read = ['/a/b\\c']\n",
              "unsupported configuration path \"/a/b\\\\c\" using POSIX \
               path syntax" );
            ( "[permissions.filesystem]\ndeny_read = ['/a}b/*.key']\n",
              "unsupported configuration path \"/a}b\" using POSIX path \
               syntax" );
            ( "[permissions.filesystem]\ndeny_read = ['/ok', '/a]b']\n",
              "unsupported configuration path \"/a]b\" using POSIX path \
               syntax" );
          ]
     && List.for_all valid
          [
            "[permissions.filesystem]\ndeny_read = ['./private/**/*.txt']\n";
            "[permissions.filesystem]\ndeny_read = ['~/secret']\n";
            "[permissions.filesystem]\ndeny_read = ['a]b/key']\n";
            "[permissions.filesystem]\ndeny_read = ['/a/*.txt']\n";
            "[permissions.filesystem]\ndeny_read = []\n";
          ]
     (* NUL cannot appear in TOML text; construct the table
        directly, as a JSON-delivered fragment could carry it *)
     && Typed.validate_requirements_toml
          (T.Table
             [
               ( "permissions",
                 T.Table
                   [
                     ( "filesystem",
                       T.Table
                         [
                           ( "deny_read",
                             T.Array [ T.String "/a/\x00b" ] );
                         ] );
                   ] );
             ])
        = Error
            "unsupported configuration path \"/a/\\0b\" using POSIX path \
             syntax"
     && Typed.validate_requirements_toml
          (T.Table [ ("sqlite_home", T.String "/a/\x00b") ])
        = Error
            "unsupported configuration path \"/a/\\0b\" using POSIX path \
             syntax");
  check "network_requirements_table_cannot_define_a_permission_profile"
    (List.for_all
       (fun field ->
         invalid_exact
           ("[permissions.network]\n" ^ field ^ "\n")
           "`permissions.network` in requirements.toml is reserved for \
            shared network constraints; rename the managed profile (for \
            example, to `network-access`) and update \
            `default_permissions`, `allowed_permission_profiles`, and \
            `extends`; check saved session profile references. Profiles \
            named `network` in config.toml remain valid")
       [
         "";
         "description = 'network profile'";
         "extends = ':workspace'";
         "workspace_roots = {}";
         "filesystem = {}";
         "network = {}";
         "credentials = {}";
       ]);
  check "allow_appshots_false_is_still_configured"
    (get [ "allow_appshots" ] "allow_appshots = false\n"
     = Some (T.Boolean false)
    && not (empty "allow_appshots = false\n")
    && empty "");
  check "allow_remote_control_false_is_still_configured"
    (get [ "allow_remote_control" ] "allow_remote_control = false\n"
     = Some (T.Boolean false)
    && not (empty "allow_remote_control = false\n")
    && composed_get [ "allow_remote_control" ]
         [ layer "a" "allow_remote_control = false\n" ]
       = Some (T.Boolean false));
  check "deserialize_browser_and_computer_use_requirements"
    (let src =
       "allow_browser_and_computer_use = false\n[browser_use]\n\
        allow_history_access = false\ndisable_auto_review = true\n\
        allow_global_persistent_approval = false\n\
        [browser_use.default_origin_policy]\naccess = 'deny'\n\
        downloads = 'allow'\nuploads = 'deny'\n\
        full_cdp_access = 'allow'\nauto_review = 'deny'\n\
        persistent_approval = false\n\
        access_approval_lifetime = 'turn'\n\
        [browser_use.origins.'https://example.com']\naccess = 'allow'\n\
        downloads = 'deny'\npersistent_approval = true\n\
        access_approval_lifetime = 'thread'\n\
        [computer_use]\nallow_locked_computer_use = false\n\
        allow_persistent_approval = false\ndefault_app_access = 'deny'\n\
        [computer_use.macos.bundle_ids]\n\
        'com.apple.Safari' = 'allow'\n\
        [computer_use.windows.aumids]\n\
        'Microsoft.Paint_8wekyb3d8bbwe!App' = 'allow'\n\
        [[computer_use.windows.exes]]\n\
        publisher_name = 'CN=Google LLC'\n\
        product_name = 'Google Chrome'\nbinary_name = 'chrome.exe'\n\
        access = 'deny'\n"
     in
     valid src
     && get [ "allow_browser_and_computer_use" ] src
        = Some (T.Boolean false)
     && get [ "browser_use"; "default_origin_policy"; "access" ] src
        = Some (T.String "deny")
     && get
          [ "browser_use"; "origins"; "https://example.com"; "access" ]
          src
        = Some (T.String "allow")
     && get [ "computer_use"; "default_app_access" ] src
        = Some (T.String "deny")
     && get [ "computer_use"; "macos"; "bundle_ids"; "com.apple.Safari" ]
          src
        = Some (T.String "allow")
     && invalid_exact
          "[browser_use.default_origin_policy]\naccess = 'maybe'\n"
          "unknown variant `maybe` for \
           `browser_use.default_origin_policy.access`, expected \
           `allow` or `deny`"
     && invalid_exact "[computer_use]\ndefault_app_access = 'maybe'\n"
          "unknown variant `maybe` for \
           `computer_use.default_app_access`, expected `allow` or \
           `deny`"
     && invalid_exact "[computer_use]\ndefault_app_access = 1\n"
          "invalid type: integer `1`, expected a string for \
           `computer_use.default_app_access`"
     && invalid_exact
          "[browser_use.default_origin_policy]\n\
           access_approval_lifetime = 'forever'\n"
          "unknown variant `forever` for \
           `browser_use.default_origin_policy.access_approval_lifetime`, \
           expected `turn` or `thread`"
     && invalid_exact
          "[browser_use.default_origin_policy]\n\
           persistent_approval = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for \
           `browser_use.default_origin_policy.persistent_approval`"
     (* no deny_unknown_fields on these requirement tables *)
     && List.for_all valid
          [
            "[computer_use]\nfuture_key = true\n";
            "[browser_use.default_origin_policy]\nfuture_key = 'x'\n";
            "[browser_use.extension]\nfuture_key = true\n";
            "[computer_use.windows]\nfuture_key = true\n";
            "[[computer_use.windows.exes]]\npublisher_name = 'P'\n\
             product_name = 'Q'\naccess = 'allow'\nfuture_key = 1\n";
          ]
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "browser_use = 1\n",
              "invalid type: integer `1`, expected a table for `browser_use`" );
            ( "computer_use = 'x'\n",
              "invalid type: string \"x\", expected a table for `computer_use`" );
            ( "[browser_use]\nextension = 1\n",
              "invalid type: integer `1`, expected a table for `browser_use.extension`" );
            ( "[browser_use]\norigins = 1\n",
              "invalid type: integer `1`, expected a table for `browser_use.origins`" );
            ( "[browser_use]\ndefault_origin_policy = 1\n",
              "invalid type: integer `1`, expected a table for \
               `browser_use.default_origin_policy`" );
            ( "[computer_use]\nmacos = 1\n",
              "invalid type: integer `1`, expected a table for `computer_use.macos`" );
            ( "[computer_use]\nwindows = 1\n",
              "invalid type: integer `1`, expected a table for `computer_use.windows`" );
            ( "[computer_use.macos]\nbundle_ids = 'x'\n",
              "invalid type: string \"x\", expected a table for \
               `computer_use.macos.bundle_ids`" );
            ( "[computer_use.windows]\naumids = []\n",
              "invalid type: sequence, expected a table for \
               `computer_use.windows.aumids`" );
            ( "[[computer_use.windows.exes]]\npublisher_name = 'P'\n\
               product_name = 'Q'\nbinary_name = 1\naccess = 'allow'\n",
              "computer_use.windows.exes entries require \
               publisher_name, product_name and access" );
          ]);

  check "browser_and_computer_use_leaf_requirements_are_not_empty"
    (List.for_all
       (fun src -> valid src && not (empty src))
       [
         "[browser_use]\nallow_history_access = false\n";
         "[browser_use]\ndisable_auto_review = true\n";
         "[browser_use]\nallow_global_persistent_approval = false\n";
         "[browser_use.default_origin_policy]\naccess = 'deny'\n";
         "[browser_use.default_origin_policy]\ndownloads = 'deny'\n";
         "[browser_use.default_origin_policy]\nuploads = 'deny'\n";
         "[browser_use.default_origin_policy]\nfull_cdp_access = 'deny'\n";
         "[browser_use.default_origin_policy]\nauto_review = 'deny'\n";
         "[browser_use.default_origin_policy]\npersistent_approval = false\n";
         "[browser_use.default_origin_policy]\n\
          access_approval_lifetime = 'turn'\n";
         "[browser_use.origins.'https://example.com']\naccess = 'deny'\n";
         "[browser_use.origins.'https://example.com']\ndownloads = 'deny'\n";
         "[browser_use.origins.'https://example.com']\nuploads = 'deny'\n";
         "[browser_use.origins.'https://example.com']\n\
          full_cdp_access = 'deny'\n";
         "[browser_use.origins.'https://example.com']\nauto_review = 'deny'\n";
         "[browser_use.origins.'https://example.com']\n\
          persistent_approval = false\n";
         "[browser_use.origins.'https://example.com']\n\
          access_approval_lifetime = 'turn'\n";
         "[computer_use]\nallow_persistent_approval = false\n";
         "[computer_use]\ndefault_app_access = 'deny'\n";
         "[computer_use.macos.bundle_ids]\n'com.example.App' = 'deny'\n";
         "[computer_use.windows.aumids]\n'Example.App_123!Main' = 'deny'\n";
         "[[computer_use.windows.exes]]\npublisher_name = 'CN=Example Corp'\n\
          product_name = 'Example App'\naccess = 'deny'\n";
       ]);
  check "deserialize_new_thread_model_defaults"
    (let src =
       "[models.new_thread]\nmodel = 'managed-model'\n\
        model_reasoning_effort = 'medium'\nservice_tier = 'fast'\n"
     in
     valid src
     && get [ "models"; "new_thread"; "model" ] src
        = Some (T.String "managed-model")
     && get [ "models"; "new_thread"; "model_reasoning_effort" ] src
        = Some (T.String "medium")
     && get [ "models"; "new_thread"; "service_tier" ] src
        = Some (T.String "fast")
     && not (empty src)
     (* ReasoningEffort::Custom: any non-empty string, incl.
        "persistent"; only "" is rejected *)
     && valid "[models.new_thread]\nmodel_reasoning_effort = 'huge'\n"
     && valid
          "[models.new_thread]\nmodel_reasoning_effort = 'persistent'\n"
     && invalid_exact "[models.new_thread]\nmodel_reasoning_effort = ''\n"
          "reasoning_effort must not be empty"
     && invalid_exact "[models.new_thread]\nmodel_reasoning_effort = 1\n"
          "invalid type: integer `1`, expected a string for \
           `models.new_thread.model_reasoning_effort`"
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "[models.new_thread]\nmodel = 1\n",
              "invalid type: integer `1`, expected a string for \
               `models.new_thread.model`" );
            ( "[models.new_thread]\nservice_tier = 1\n",
              "invalid type: integer `1`, expected a string for \
               `models.new_thread.service_tier`" );
            ( "[computer_use]\nallow_locked_computer_use = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `computer_use.allow_locked_computer_use`" );
            ( "[computer_use]\nallow_persistent_approval = 1\n",
              "invalid type: integer `1`, expected a boolean for \
               `computer_use.allow_persistent_approval`" );
            ( "[windows]\nallow_mxc = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for `windows.allow_mxc`" );
            ( "[windows]\nrequire_mxc = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `windows.require_mxc`" );
            ( "[feedback]\nenabled = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for `feedback.enabled`" );
            ( "[auto_review]\nrequired_on_models = 'x'\n",
              "invalid type: string \"x\", expected a list of strings for \
               `auto_review.required_on_models`" );
            ( "[auto_review]\nignore_rules = [1]\n",
              "invalid type: integer `1`, expected a string for \
               `auto_review.ignore_rules`" );
            ( "[marketplaces]\nrestrict_to_allowed_sources = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `marketplaces.restrict_to_allowed_sources`" );
            ( "models = 1\n",
              "invalid type: integer `1`, expected a table for `models`" );
            ( "[models]\nnew_thread = 1\n",
              "invalid type: integer `1`, expected a table for `models.new_thread`" );
            ( "windows = 1\n",
              "invalid type: integer `1`, expected a table for `windows`" );
            ( "feedback = 1\n",
              "invalid type: integer `1`, expected a table for `feedback`" );
            ( "auto_review = 1\n",
              "invalid type: integer `1`, expected a table for `auto_review`" );
            ( "in_app_browser = 1\n",
              "invalid type: integer `1`, expected a table for `in_app_browser`" );
            ( "application = 1\n",
              "invalid type: integer `1`, expected a table for `application`" );
            ( "features = 1\n",
              "invalid type: integer `1`, expected a table for `features`" );
            ( "allowed_permission_profiles = 1\n",
              "invalid type: integer `1`, expected a table for \
               `allowed_permission_profiles`" );
            ( "apps = 1\n", "invalid type: integer `1`, expected a table for `apps`" );
            ( "marketplaces = 1\n",
              "invalid type: integer `1`, expected a table for `marketplaces`" );
          ]
     (* no deny_unknown_fields on these tables upstream *)
     && List.for_all valid
          [
            "[models]\nfuture_key = true\n";
            "[models.new_thread]\nfuture_key = true\n";
            "[windows]\nfuture_key = true\n";
            "[feedback]\nfuture_key = true\n";
            "[auto_review]\nfuture_key = true\n";
            "[in_app_browser]\nfuture_key = true\n";
          ]
     (* but application/marketplaces keep deny_unknown_fields *)
     && invalid_exact "[application]\nfuture_key = true\n"
          "unknown field `future_key` in application"
     && invalid_exact "[marketplaces]\nfuture_key = true\n"
          "unknown field `future_key` in marketplaces");
  check "auto_review_required_for_model_matches_exact_provider_aliases"
    (let req =
       match
         Req.decode_requirements ~source:Req.Unknown
           (parse "[auto_review]\nrequired_on_models = ['protected-model']\n")
       with
       | Ok req -> req
       | Error e -> failwith e
     in
     List.for_all
       (fun (model, expected) ->
         Req.auto_review_required_for_model req model = expected)
       [
         ("protected-model", true);
         ("protected-model-preview", false);
         ("provider_1/protected-model", true);
         ("/protected-model", false);
         ("bad.provider/protected-model", false);
         ("provider/nested/protected-model", false);
       ]);
  check "deserialize_guardian_policy_config"
    (let src =
       "guardian_policy_config = \"\"\"\n\
        Use the cloud-managed guardian policy.\n\"\"\"\n\
        guardian_extra_policy = \"\"\"\n\
        Use the cloud-managed extra policy.\n\"\"\"\n"
     in
     valid src
     && get [ "guardian_policy_config" ] src
        = Some (T.String "Use the cloud-managed guardian policy.\n")
     && get [ "guardian_extra_policy" ] src
        = Some (T.String "Use the cloud-managed extra policy.\n")
     && not (empty src));
  check "blank_guardian_policy_config_is_empty"
    (List.for_all
       (fun key ->
         empty (key ^ " = \"\"\"\n\n\"\"\"\n")
         && not (empty (key ^ " = 'Use the managed policy.'\n")))
       [ "guardian_policy_config"; "guardian_extra_policy" ]);
  check "allowed_approvals_reviewers_is_not_empty"
    (not (empty "allowed_approvals_reviewers = ['user']\n")
    && (match view "allowed_approvals_reviewers = ['user']\n" with
        | Some v -> v.Typed.reviewer_default = "user"
        | None -> false));
  check "deserialize_filesystem_deny_read_requirements"
    (let contents =
       "[permissions.filesystem]\n\
        deny_read = ['/home/alice/.gitconfig', '/home/alice/.ssh']\n"
     in
     composed_get [ "permissions"; "filesystem"; "deny_read" ]
       [ layer "a" contents ]
     = Some
         (T.Array
            [ T.String "/home/alice/.gitconfig"; T.String "/home/alice/.ssh" ])
     && (match
           compose
             [
               {
                 Req.source = Req.Unknown;
                 contents;
                 base_dir = None;
               };
             ]
         with
        | Ok (Some req) ->
            Req.field_source req "permissions" = Req.Unknown
            && T.get_path [ "permissions"; "filesystem"; "deny_read" ]
                 req.Req.raw
               = Some
                   (T.Array
                      [
                        T.String "/home/alice/.gitconfig";
                        T.String "/home/alice/.ssh";
                      ])
        | _ -> false));

  check "deserialize_filesystem_deny_read_glob_requirements"
    (let base = Filename.get_temp_dir_name () in
     (match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source = Req.Unknown;
             contents =
               "[permissions.filesystem]\ndeny_read = ['./private/**/*.txt']\n";
             base_dir = Some base;
           };
         ]
     with
    | Ok (Some req) ->
        T.get_path [ "permissions"; "filesystem"; "deny_read" ] req.Req.raw
        = Some (T.Array [ T.String (base ^ "/private/**/*.txt") ])
        && Req.field_source req "permissions"
           = Req.Unknown
    | _ -> false)
     (* round 23: FilesystemDenyReadPattern::from_input exact
        resolution (literal prefix only for globs, suffix verbatim) *)
     && List.for_all
          (fun (base_dir, pattern, expected) ->
            deny_read_composed base_dir pattern
            = Some (T.Array [ T.String expected ]))
          [
            (Some "/base", "private/key", "/base/private/key");
            (Some "/base", "./private", "/base/private");
            (Some "/base", "../shared/key", "/shared/key");
            (Some "/base/dir", "a/../b", "/base/dir/b");
            (Some "/base", "", "/base");
            (Some "/base", ".", "/base");
            (Some "/base", "*.txt", "/base/*.txt");
            (Some "/base", "private/*.key", "/base/private/*.key");
            (Some "/base", "/abs/*.key", "/abs/*.key");
            (None, "/*.key", "/*.key");
            (None, "/a/b/", "/a/b");
            (None, "/a//b", "/a/b");
            (None, "/a/./b", "/a/b");
            (None, "/a/../b", "/b");
            (Some "/base", "~someone/key", "/base/~someone/key");
            (Some "/base", "a[bc]d", "/base/a[bc]d");
            (Some "/base", "private/file?.txt", "/base/private/file?.txt");
          ]
     (* from_input exact rejections: missing facts, glob syntax in
        the literal prefix or introduced by base/home facts, and
        ] { } / backslash in a literal denial *)
     && List.for_all
          (fun (base_dir, pattern, message) ->
            deny_read_err_exact base_dir pattern message)
          [
            ( None,
              "private/key",
              "path `private/key` is not absolute using POSIX path syntax"
            );
            ( None,
              "*.txt",
              "path `.` is not absolute using POSIX path syntax" );
            ( None,
              "",
              "path `` is not absolute using POSIX path syntax" );
            ( Some "/home/sam[1]",
              "private/key",
              "unsupported configuration path \
               \"/home/sam[1]/private/key\" using POSIX path syntax" );
            ( Some "/home/sam[1]",
              "private/*.key",
              "unsupported configuration path \"/home/sam[1]/private\" \
               using POSIX path syntax" );
            ( Some "/base",
              "a]b/key",
              "unsupported configuration path \"/base/a]b/key\" using \
               POSIX path syntax" );
            ( Some "/base",
              "a{b}/key",
              "unsupported configuration path \"/base/a{b}/key\" using \
               POSIX path syntax" );
            ( Some "/base",
              "a}b/*.key",
              "unsupported configuration path \"/base/a}b\" using POSIX \
               path syntax" );
            ( None,
              "/a/b]c",
              "unsupported configuration path \"/a/b]c\" using POSIX path \
               syntax" );
            ( None,
              "/a/b\\c",
              "unsupported configuration path \"/a/b\\\\c\" using POSIX \
               path syntax" );
            ( Some "/base",
              "a\\b/*.key",
              "unsupported configuration path \"/base/a\\\\b\" using POSIX \
               path syntax" );
            ( None,
              "/a/{x,y}/*.txt",
              "unsupported configuration path \"/a/{x,y}\" using POSIX \
               path syntax" );
          ]
     (* home-relative denials use $HOME exactly; a glob-bearing
        home rejects literal and glob denials alike *)
     && (let old_home = Sys.getenv_opt "HOME" in
         Unix.putenv "HOME" "/home/alice";
         let resolved =
           deny_read_composed None "~/secret"
           = Some (T.Array [ T.String "/home/alice/secret" ])
           && deny_read_composed None "~"
              = Some (T.Array [ T.String "/home/alice" ])
           && deny_read_composed None "~/private/*.key"
              = Some (T.Array [ T.String "/home/alice/private/*.key" ])
         in
         Unix.putenv "HOME" "/home/sam[1]";
         let rejected =
           deny_read_err_exact None "~/private/key"
             "unsupported configuration path \
              \"/home/sam[1]/private/key\" using POSIX path syntax"
           && deny_read_err_exact None "~/private/*.key"
                "unsupported configuration path \
                 \"/home/sam[1]/private\" using POSIX path syntax"
         in
         (match old_home with
          | Some home -> Unix.putenv "HOME" home
          | None -> Unix.putenv "HOME" "");
         resolved && rejected));
  check "deserialize_allowed_approval_policies"
    (match
       Req.decode_requirements ~source:Req.Unknown
         (parse "allowed_approval_policies = ['on-request', 'never']\n")
     with
    | Ok req -> (
        match Req.constrained_requirements_of req with
        | Ok constrained ->
            let approval = constrained.Req.approval_policy.Req.constrained in
            Req.constrained_get approval = Ty.On_request
            && Req.constrained_can_set approval Ty.On_request = Ok ()
            && Req.constrained_can_set approval Ty.Unless_trusted
               = Error
                   (Req.Invalid_value
                      {
                        field_name = "approval_policy";
                        candidate = "UnlessTrusted";
                        allowed = "[OnRequest, Never]";
                        requirement_source = Req.Unknown;
                      })
            && Req.constrained_can_set
                 constrained.Req.sandbox_mode.Req.constrained Ty.Read_only
               = Ok ()
        | Error _ -> false)
    | Error _ -> false);
  check "deserialize_allowed_approvals_reviewers"
    (match view "allowed_approvals_reviewers = ['auto_review', 'user']\n" with
     | Some v ->
         v.Typed.reviewer_default = "auto_review"
         && v.Typed.reviewer_allowed = Some [ "auto_review"; "user" ]
         && List.for_all valid
              [
                "allowed_approval_policies = ['untrusted', 'on-failure', \
                 'on-request', 'never']\n";
                "allowed_approval_policies = [{ granular = { \
                 sandbox_approval = true, rules = false, \
                 mcp_elicitations = true } }]\n";
                "allowed_approval_policies = [{ granular = { \
                 sandbox_approval = true, rules = false, \
                 skill_approval = true, request_permissions = true, \
                 mcp_elicitations = true } }]\n";
              ]
         && List.for_all
              (fun (src, expected) -> invalid_exact src expected)
              [
                ( "allowed_approval_policies = ['granular']\n",
                  "unknown variant `granular` for \
                   `allowed_approval_policies`, expected one of \
                   `untrusted`, `on-failure`, `on-request`, `never`, \
                   `granular`" );
                ( "allowed_approval_policies = [{ granular = { \
                   rules = true, mcp_elicitations = true } }]\n",
                  "missing field `sandbox_approval` in granular \
                   approval config" );
                ( "allowed_approval_policies = [{ granular = { \
                   sandbox_approval = 'yes', rules = true, \
                   mcp_elicitations = true } }]\n",
                  "invalid type: string \"yes\", expected a boolean for \
                   `granular.sandbox_approval`" );
                ( "allowed_approval_policies = [{ bogus = {} }]\n",
                  "unknown variant `bogus` for \
                   `allowed_approval_policies`, expected one of \
                   `untrusted`, `on-failure`, `on-request`, `granular`, \
                   `never`" );
                ( "allowed_approval_policies = [1]\n",
                  "invalid type: integer `1`, expected a string for \
                   `allowed_approval_policies`" );
              ]
     | None -> false);
  check "deserialize_allowed_windows_sandbox_implementations"
    (let matrix allow_mxc =
       match
         view
           ("[windows]\nallowed_sandbox_implementations = ['elevated']\n"
           ^ allow_mxc)
       with
       | Some v ->
           List.map (Typed.can_set_windows v)
             [ Some "elevated"; Some "unelevated"; Some "mxc"; None ]
       | None -> []
     in
     not (empty "[windows]\nrequire_mxc = true\n")
     && (match
           view "[windows]\nallowed_sandbox_implementations = ['elevated']\n"
         with
         | Some v ->
        v.Typed.windows_default = Some "elevated"
        && v.Typed.windows_allowed = Some [ "elevated" ]
         | None -> false)
     && matrix "" = [ true; false; true; false ]
     && matrix "allow_mxc = true\n" = [ true; false; true; false ]
     && matrix "allow_mxc = false\n" = [ true; false; false; false ]);
  check "empty_allowed_windows_sandbox_implementations_is_rejected"
    (view "[windows]\nallowed_sandbox_implementations = []\n" = None
    && (match
          compose
            [ layer "a" "[windows]\nallowed_sandbox_implementations = []\n" ]
        with
       | Ok (Some req) -> (
           match Req.constrained_requirements_of req with
           | Error
               (Req.Empty_field
                  { field_name = "windows.allowed_sandbox_implementations" }) ->
               true
           | _ -> false)
       | _ -> false));

  check "allowed_windows_sandbox_implementations_prefer_elevated_fallback"
    (match
       view
         "[windows]\nallowed_sandbox_implementations = ['unelevated', \
          'elevated']\n"
     with
    | Some v ->
        v.Typed.windows_default = Some "elevated"
        && v.Typed.windows_allowed = Some [ "unelevated"; "elevated" ]
    | None -> false);
  check "deserialize_legacy_allowed_approvals_reviewer"
    (match
       view "allowed_approvals_reviewers = ['guardian_subagent', 'user']\n"
     with
    | Some v ->
        v.Typed.reviewer_default = "auto_review"
        && v.Typed.reviewer_allowed = Some [ "auto_review"; "user" ]
    | None -> false);

  check "empty_allowed_approvals_reviewers_is_rejected"
    (view "allowed_approvals_reviewers = []\n" = None
    && (match
          Typed.constrained_view_of (parse "allowed_approvals_reviewers = []\n")
        with
       | Error e ->
           e = "field `allowed_approvals_reviewers` cannot be empty"
       | Ok _ -> false)
    && (match
          compose [ layer "a" "allowed_approvals_reviewers = []\n" ]
        with
       | Ok (Some req) -> (
           match Req.constrained_requirements_of req with
           | Error
               (Req.Empty_field { field_name = "allowed_approvals_reviewers" }) ->
               true
           | _ -> false)
       | _ -> false));


  check "deserialize_allowed_sandbox_modes"
    (match
       compose
         [ layer "a" "allowed_sandbox_modes = ['read-only', 'workspace-write']\n" ]
     with
    | Ok (Some req) -> (
        match Req.constrained_requirements_of req with
        | Ok constrained ->
            let can_set mode =
              Req.constrained_can_set
                constrained.Req.sandbox_mode.Req.constrained mode
            in
            can_set Ty.Read_only = Ok ()
            && can_set Ty.Workspace_write = Ok ()
            && (match can_set Ty.Danger_full_access with
               | Error
                   (Req.Invalid_value
                      {
                        field_name;
                        candidate;
                        allowed;
                        requirement_source;
                      }) ->
                   field_name = "sandbox_mode"
                   && candidate = "DangerFullAccess"
                   && allowed = "[ReadOnly, WorkspaceWrite]"
                   && requirement_source
                      = Req.Enterprise_managed { id = "a"; name = "Layer a" }
               | _ -> false)
            && Typed.sandbox_debug "external-sandbox" = "ExternalSandbox"
            && req.Req.allowed_sandbox_modes
               = Some [ Req.Req_read_only; Req.Req_workspace_write ]
        | Error _ -> false)
    | _ -> false);


  check "deserialize_remote_sandbox_config_requires_hostname_patterns_list"
    (let src =
       "[[remote_sandbox_config]]\nhostname_patterns = ['*.org', \
        'runner-??.ci']\nallowed_sandbox_modes = ['read-only', \
        'workspace-write']\n"
     in
     valid src
     && get [ "remote_sandbox_config" ] src
        = Some
            (T.Array
               [
                 T.Table
                   [
                     ( "hostname_patterns",
                       T.Array [ T.String "*.org"; T.String "runner-??.ci" ]
                     );
                     ( "allowed_sandbox_modes",
                       T.Array
                         [ T.String "read-only"; T.String "workspace-write" ]
                     );
                   ];
               ])
     && invalid_exact
          "[[remote_sandbox_config]]\nhostname_patterns = '*.org'\n\
           allowed_sandbox_modes = ['read-only']\n"
          "invalid type: string \"*.org\", expected a sequence for `hostname_patterns`");

  check "remote_sandbox_config_first_match_overrides_top_level"
    (let source = Req.Legacy_managed_config_toml_from_mdm in
     let req =
       match
         Req.decode_requirements ~source
           (parse
              "allowed_sandbox_modes = ['read-only']\n\
               [[remote_sandbox_config]]\n\
               hostname_patterns = ['build-*.example.com']\n\
               allowed_sandbox_modes = ['read-only', 'workspace-write']\n\
               [[remote_sandbox_config]]\n\
               hostname_patterns = ['build-01.example.com']\n\
               allowed_sandbox_modes = ['read-only', 'danger-full-access']\n")
       with
       | Ok req -> req
       | Error e -> failwith e
     in
     let applied =
       Req.apply_remote_sandbox_config req (Some "BUILD-01.EXAMPLE.COM.")
     in
     applied.Req.allowed_sandbox_modes
     = Some [ Req.Req_read_only; Req.Req_workspace_write ]
     &&
     match Req.constrained_requirements_of applied with
     | Ok constrained ->
         let can_set mode =
           Req.constrained_can_set constrained.Req.sandbox_mode.Req.constrained
             mode
         in
         can_set Ty.Workspace_write = Ok ()
         && can_set Ty.Danger_full_access
            = Error
                (Req.Invalid_value
                   {
                     field_name = "sandbox_mode";
                     candidate = "DangerFullAccess";
                     allowed = "[ReadOnly, WorkspaceWrite]";
                     requirement_source = source;
                   })
     | Error _ -> false);
  check "remote_sandbox_config_non_match_preserves_top_level"
    (let req =
       match
         Req.decode_requirements ~source:Req.Unknown
           (parse
              "allowed_sandbox_modes = ['read-only']\n\
               [[remote_sandbox_config]]\n\
               hostname_patterns = ['build-*.example.com']\n\
               allowed_sandbox_modes = ['read-only', 'workspace-write']\n")
       with
       | Ok req -> req
       | Error e -> failwith e
     in
     let applied =
       Req.apply_remote_sandbox_config req (Some "laptop.example.com")
     in
     applied.Req.allowed_sandbox_modes = Some [ Req.Req_read_only ]
     &&
     match Req.constrained_requirements_of applied with
     | Ok constrained ->
         Req.constrained_can_set
           constrained.Req.sandbox_mode.Req.constrained
           Ty.Danger_full_access
         = Error
             (Req.Invalid_value
                {
                  field_name = "sandbox_mode";
                  candidate = "DangerFullAccess";
                  allowed = "[ReadOnly]";
                  requirement_source = Req.Unknown;
                })
     | Error _ -> false);

  check "remote_sandbox_config_does_not_override_higher_precedence_sandbox_modes"
    (let high_source = Req.Legacy_managed_config_toml_from_mdm in
     let sourced =
       Typed.merge_unset_fields
         (Typed.merge_unset_fields [] ~source:high_source
            (parse "allowed_sandbox_modes = ['read-only']\n"))
         ~source:Req.Unknown
         (parse
            "allowed_sandbox_modes = ['read-only', 'workspace-write']\n")
     in
     into_get [ "allowed_sandbox_modes" ] sourced
     = Some (T.Array [ T.String "read-only" ])
     &&
     match
       compose
         [
           {
             Req.source = Req.Unknown;
             contents =
               "[[remote_sandbox_config]]\n\
                hostname_patterns = ['runner-*.ci.example.com']\n\
                allowed_sandbox_modes = ['read-only', 'workspace-write']\n";
             base_dir = None;
           };
           {
             Req.source = high_source;
             contents = "allowed_sandbox_modes = ['read-only']\n";
             base_dir = None;
           };
         ]
     with
     | Ok (Some req) -> (
         match Req.constrained_requirements_of req with
         | Ok constrained -> (
             match
               Req.constrained_can_set
                 constrained.Req.sandbox_mode.Req.constrained
                 Ty.Workspace_write
             with
             | Error
                 (Req.Invalid_value
                    { field_name; candidate; allowed; requirement_source }) ->
                 field_name = "sandbox_mode"
                 && candidate = "WorkspaceWrite" && allowed = "[ReadOnly]"
                 && requirement_source = high_source
             | _ -> false)
         | Error _ -> false)
     | _ -> false);

  check "single_or_empty_web_search_allowlist"
    (List.for_all
       (fun (modes, default, allowed) ->
         match
           Req.decode_requirements ~source:Req.Unknown
             (parse ("allowed_web_search_modes = " ^ modes ^ "\n"))
         with
         | Error _ -> false
         | Ok req -> (
             match Req.constrained_requirements_of req with
             | Error _ -> false
             | Ok constrained ->
                 let mode = constrained.Req.web_search_mode.Req.constrained in
                 Req.constrained_get mode = default
                 && Req.constrained_can_set mode Ty.Disabled = Ok ()
                 && List.for_all
                      (fun (candidate, name) ->
                        Req.constrained_can_set mode candidate
                        =
                        if candidate = default then Ok ()
                        else
                          Error
                            (Req.Invalid_value
                               {
                                 field_name = "web_search_mode";
                                 candidate = name;
                                 allowed;
                                 requirement_source = Req.Unknown;
                               }))
                      [
                        (Ty.Cached, "Cached");
                        (Ty.Indexed, "Indexed");
                        (Ty.Live, "Live");
                      ]))
       [
         ("['cached']", Ty.Cached, "[Disabled, Cached]");
         ("['indexed']", Ty.Indexed, "[Disabled, Indexed]");
         ("['disabled']", Ty.Disabled, "[Disabled]");
         ("[]", Ty.Disabled, "[Disabled]");
       ]);

  check "deserialize_feature_requirements"
    (let src = "[features]\napps = false\npersonality = true\n" in
     valid src && not (empty src)
     &&
     match
       compose
         [ { Req.source = Req.Unknown; contents = src; base_dir = None } ]
     with
     | Ok (Some req) ->
         Req.field_source req "features" = Req.Unknown
         && T.get_path [ "features" ] req.Req.raw
            = Some
                (T.Table
                   [ ("apps", T.Boolean false); ("personality", T.Boolean true) ])
     | _ -> false);
  check "deserialize_managed_hooks_requirements"
    (let src =
       "[hooks]\nmanaged_dir = '/enterprise/hooks'\n\
        windows_managed_dir = 'C:\\enterprise\\hooks'\n\
        [[hooks.PreToolUse]]\nmatcher = '^Bash$'\n\
        [[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
        command = 'python3 /enterprise/hooks/pre.py'\ntimeout = 10\n\
        statusMessage = 'checking'\n"
     in
     valid src
     && (match
           Typed.managed_hooks_of_raw ~source:Req.Unknown (parse src)
         with
        | Some sourced ->
            let hooks = Req.constrained_get sourced.Req.constrained in
            hooks.Typed.managed_dir = Some "/enterprise/hooks"
            && hooks.Typed.windows_managed_dir
               = Some "C:\\enterprise\\hooks"
            && Typed.managed_hooks_handler_count hooks.Typed.hook_events
               = 1
            && T.get "PreToolUse" hooks.Typed.hook_events
               = Some
                   (T.Array
                      [
                        T.Table
                          [
                            ("matcher", T.String "^Bash$");
                            ( "hooks",
                              T.Array
                                [
                                  T.Table
                                    [
                                      ("type", T.String "command");
                                      ( "command",
                                        T.String
                                          "python3 /enterprise/hooks/pre.py" );
                                      ("timeout", T.Integer 10L);
                                      ("statusMessage", T.String "checking");
                                    ];
                                ] );
                          ];
                      ])
        | None -> false)
     (* round 20: ManagedHooksRequirementsToml / HookHandlerConfig
        shapes fail deserialize exactly instead of being dropped by
        the hooks composer *)
     && List.for_all
          (fun (src, message) -> invalid_exact src message)
          [
            ("hooks = 7\n", "invalid type: integer `7`, expected a table for `hooks`");
            ( "[hooks]\nmanaged_dir = 1\n",
              "invalid type: integer `1`, expected a string for `hooks.managed_dir`" );
            ( "[hooks]\nwindows_managed_dir = true\n",
              "invalid type: boolean `true`, expected a string for \
               `hooks.windows_managed_dir`" );
            ( "[hooks]\nPreToolUse = 'x'\n",
              "invalid type for `hooks.PreToolUse`, expected a list" );
            ( "[[hooks.PreToolUse]]\nmatcher = 1\n",
              "invalid type: integer `1`, expected a string for \
               `hooks.PreToolUse.matcher`" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'bogus'\n",
              "unknown variant `bogus` for `hooks.PreToolUse.hooks.type`, \
               expected one of `command`, `mcp_tool`, `prompt`, `agent`" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ncommand = 'x'\n",
              "missing field `type` in hooks.PreToolUse.hooks" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n",
              "missing field `command` in hooks.PreToolUse.hooks" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\ntimeout = -1\n",
              "invalid type for `hooks.PreToolUse.hooks.timeout`, expected \
               a nonnegative integer" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\nonFailure = 'explode'\n",
              "unknown variant `explode` for \
               `hooks.PreToolUse.hooks.onFailure`, expected one of \
               `continue`, `block`" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
               command = 'x'\ncommandWindows = 'y'\ncommand_windows = 'z'\n",
              "duplicate field `commandWindows` in hooks.PreToolUse.hooks" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'mcp_tool'\n\
               server = 's'\n",
              "missing field `tool` in hooks.PreToolUse.hooks" );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'mcp_tool'\n\
               server = 's'\ntool = 't'\ninput = 7\n",
              "invalid type: integer `7`, expected a table for \
               `hooks.PreToolUse.hooks.input`" );
          ]
     && List.for_all valid
          [
            "[[hooks.Stop]]\n[[hooks.Stop.hooks]]\ntype = 'prompt'\n\
             [[hooks.Stop.hooks]]\ntype = 'agent'\n";
            "[hooks]\nfuture_event = [{bogus = 1}]\n";
            "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'mcp_tool'\n\
             server = 's'\ntool = 't'\ninput = {path = '/tmp'}\n\
             timeout = 5\nonFailure = 'block'\n";
          ]
     (* round 24: HookEventsToml fields are PascalCase renames only;
        snake_case spellings are unknown keys the flatten struct
        drops -- ill-typed ones never error, well-typed ones never
        compose (28 pins), unlike the occx read extension removed
        this round *)
     && List.for_all
          (fun snake ->
            valid ("[hooks]\n" ^ snake ^ " = 'x'\n")
            && composed_get [ "hooks" ]
                 [
                   layer "snake"
                     ("[[hooks." ^ snake ^ "]]\n[[hooks." ^ snake
                    ^ ".hooks]]\ntype = 'command'\ncommand = 'x'\n");
                 ]
               = None)
          [
            "pre_model_request";
            "post_model_request";
            "pre_tool_use";
            "permission_request";
            "post_tool_use";
            "pre_compact";
            "post_compact";
            "session_start";
            "session_end";
            "user_prompt_submit";
            "subagent_start";
            "subagent_stop";
            "stop";
            "interrupt";
          ]
     && composed_eq
          [
            layer "mixed"
              "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\n\
               type = 'command'\ncommand = 'keep'\n\
               [[hooks.post_tool_use]]\n[[hooks.post_tool_use.hooks]]\n\
               type = 'command'\ncommand = 'drop'\n";
          ]
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\n\
           type = 'command'\ncommand = 'keep'\n"
     && composed_eq
          [
            layer "dir"
              "[hooks]\nmanaged_dir = '/enterprise/hooks'\n\
               [[hooks.session_start]]\n[[hooks.session_start.hooks]]\n\
               type = 'command'\ncommand = 'drop'\n";
          ]
          "[hooks]\nmanaged_dir = '/enterprise/hooks'\n");
  check "managed_hooks_constraint_rejects_drift"
    (let raw =
       parse
         "[hooks]\nmanaged_dir = '/enterprise/hooks'\n\
          [[hooks.PreToolUse]]\nmatcher = '^Bash$'\n\
          [[hooks.PreToolUse.hooks]]\ntype = 'command'\n\
          command = 'python3 /enterprise/hooks/pre.py'\n"
     in
     match Typed.managed_hooks_of_raw ~source:Req.Unknown raw with
     | Some managed ->
         managed.Req.source = Some Req.Unknown
         && (Req.constrained_get managed.Req.constrained).Typed.managed_dir
            = Some "/enterprise/hooks"
         &&
         (match
            Req.constrained_set managed.Req.constrained
              {
                Typed.managed_dir = Some "/other/hooks";
                windows_managed_dir = None;
                hook_events = T.Table [];
              }
          with
          | Error
              (Req.Invalid_value
                 { field_name; requirement_source; _ }) ->
              field_name = "hooks" && requirement_source = Req.Unknown
          | _ -> false)
         && (Req.constrained_get managed.Req.constrained).Typed.managed_dir
            = Some "/enterprise/hooks"
     | None -> false);
  check "network_proxy_and_experimental_network_are_equivalent_aliases"
    (let spelling table =
       Printf.sprintf
         "[%s]\nenabled = true\nmanaged_allowed_domains_only = true\n\
          [%s.domains]\n'api.example.com' = 'allow'\n"
         table table
     in
     (* both spellings decode to the same canonical network table *)
     composed_get [ "permissions"; "network" ]
       [ layer "a" (spelling "network_proxy") ]
     = composed_get [ "permissions"; "network" ]
         [ layer "a" (spelling "experimental_network") ]
     && composed_get
          [ "permissions"; "network"; "domains"; "api.example.com" ]
          [ layer "a" (spelling "experimental_network") ]
        = Some (T.String "allow")
     && List.for_all
          (fun table ->
            (* dual spelling with equivalent IPv6 denied domains agrees *)
            composed_get
              [ "permissions"; "network"; "domains"; "2001:db8::1" ]
              [
                layer "a"
                  (Printf.sprintf
                     "[%s]\ndenied_domains = ['2001:db8::1']\n\
                      [permissions.network]\n\
                      denied_domains = ['2001:0db8:0:0:0:0:0:1']\n"
                     table);
              ]
            = Some (T.String "deny")
            && List.for_all
                 (fun values ->
                   invalid_exact
                     (Printf.sprintf "[network_proxy]\n%s\n\
                                      [experimental_network]\n%s\n"
                        values values)
                     "duplicate field `network` in requirements.toml \
                      (network_proxy / experimental_network)")
                 [ ""; "enabled = true" ])
          [ "network_proxy"; "experimental_network" ]
     (* round 20: RawNetworkRequirementsToml typed scalars, ports,
        permission maps and header injections fail deserialize
        exactly (both spellings, plus permissions.network) *)
     && List.for_all
          (fun (src, message) -> invalid_exact src message)
          [
            ( "[network_proxy]\nenabled = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `network_proxy.enabled`" );
            ( "[experimental_network]\nhttp_port = 70000\n",
              "invalid value: integer `70000`, expected u16 for \
               `experimental_network.http_port`" );
            ( "[network_proxy]\nsocks_port = -1\n",
              "invalid value: integer `-1`, expected u16 for \
               `network_proxy.socks_port`" );
            ( "[network_proxy]\nhttp_port = '8080'\n",
              "invalid type for `network_proxy.http_port`, expected u16" );
            ( "[network_proxy.domains]\n'a.test' = 'maybe'\n",
              "unknown variant `maybe` for `network_proxy.domains.a.test`, \
               expected one of `allow`, `deny`" );
            ( "[network_proxy]\ndomains = 7\n",
              "invalid type: integer `7`, expected a table for `network_proxy.domains`" );
            ( "[network_proxy]\nreview_domains = [1]\n",
              "invalid type: integer `1`, expected a string for \
               `network_proxy.review_domains`" );
            ( "[network_proxy.unix_sockets]\n'/tmp/x.sock' = 1\n",
              "invalid type: integer `1`, expected a string for \
               `network_proxy.unix_sockets./tmp/x.sock`" );
            ( "[[network_proxy.header_injections]]\nmethods = ['GET']\n\
               path_prefixes = ['/']\n\
               [network_proxy.header_injections.headers]\n'x-a' = 'b'\n",
              "missing field `host` in network_proxy.header_injections" );
            ( "[[network_proxy.header_injections]]\nhost = 'a.test'\n\
               methods = 'GET'\npath_prefixes = ['/']\n\
               [network_proxy.header_injections.headers]\n'x-a' = 'b'\n",
              "invalid type: string \"GET\", expected a list of strings for \
               `network_proxy.header_injections.methods`" );
            ( "[[network_proxy.header_injections]]\nhost = 'a.test'\n\
               methods = ['GET']\npath_prefixes = ['/']\n",
              "missing field `headers` in network_proxy.header_injections" );
            ( "[permissions.network]\nenabled = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `permissions.network.enabled`" );
            ( "[permissions.network]\nhttp_port = 65536\n",
              "invalid value: integer `65536`, expected u16 for \
               `permissions.network.http_port`" );
          ]
     && List.for_all valid
          [
            "[network_proxy]\nhttp_port = 0\nsocks_port = 65535\n\
             future_setting = 1\n";
            "[[experimental_network.header_injections]]\n\
             host = 'a.test'\nmethods = []\npath_prefixes = []\n\
             [experimental_network.header_injections.headers]\n";
          ]
     (* round 23: serde rename = "network_proxy" with alias
        "experimental_network" -- a plain [network] table is an
        unknown top-level key: ignored however ill-typed, never
        composed into network requirements, and it does not
        shadow a real network_proxy layer *)
     && List.for_all valid
          [
            "[network]\nenabled = 'yes'\n";
            "[network]\nhttp_port = 70000\n";
            "network = 7\n";
            "network = 'enabled'\n";
            "[network.domains]\n'a.test' = 'maybe'\n";
            "[network]\ndomains = {}\nallowed_domains = []\n";
          ]
     && composed_get [ "network" ]
          [ layer "a" "[network]\nenabled = false\n" ]
        = None
     && composed_get [ "permissions"; "network" ]
          [ layer "a" "[network]\nenabled = false\n" ]
        = None
     && composed_get [ "network"; "enabled" ]
          [
            layer "a"
              "[network]\nenabled = 'yes'\n[network_proxy]\n\
               enabled = true\n";
          ]
        = Some (T.Boolean true)
     && composed_get [ "permissions"; "network"; "enabled" ]
          [
            layer "a"
              "[network]\nenabled = false\n[experimental_network]\n\
               enabled = true\n";
          ]
        = Some (T.Boolean true));
  check "permissions_network_requirements_are_preserved_as_constraints_with_source"
    (let contents =
       "[permissions.network]\nenabled = true\n\
        allow_upstream_proxy = false\ntransparent_tcp = true\n\
        dangerously_allow_all_unix_sockets = true\n\
        managed_allowed_domains_only = true\nallow_local_binding = false\n\
        future_setting = 'ignored'\n\
        [permissions.network.domains]\n'api.example.com' = 'allow'\n\
        '*.openai.com' = 'allow'\n'blocked.example.com' = 'deny'\n\
        [permissions.network.unix_sockets]\n'/tmp/example.sock' = 'allow'\n\
        '/tmp/blocked.sock' = 'deny'\n\
        [[permissions.network.header_injections]]\n\
        host = 'api.example.com'\nmethods = ['POST']\n\
        path_prefixes = ['/console/v1']\n\
        [permissions.network.header_injections.headers]\n\
        'x-statsig-change-source' = 'codex'\n"
     in
     match
       compose
         [ { Req.source = Req.Legacy_managed_config_toml_from_mdm;
             contents; base_dir = None } ]
     with
     | Ok (Some req) -> (
         match Req.network_requirements_of req with
         | Ok (Some network) ->
             network.Req.enabled = Some true
             && network.Req.transparent_tcp = Some true
             && network.Req.allow_upstream_proxy = Some false
             && network.Req.dangerously_allow_all_unix_sockets = Some true
             && network.Req.managed_allowed_domains_only = Some true
             && network.Req.allow_local_binding = Some false
             && network.Req.domains
                = Some
                    [
                      ("*.openai.com", Req.Domain_allow);
                      ("api.example.com", Req.Domain_allow);
                      ("blocked.example.com", Req.Domain_deny);
                    ]
             && network.Req.unix_sockets
                = Some
                    [
                      ("/tmp/blocked.sock", Req.Domain_deny);
                      ("/tmp/example.sock", Req.Domain_allow);
                    ]
             &&
             (match network.Req.header_injections with
             | Some [ injection ] ->
                 injection.Req.host = "api.example.com"
                 && injection.Req.methods = [ "POST" ]
                 && injection.Req.path_prefixes = [ "/console/v1" ]
                 && injection.Req.headers
                    = [ ("x-statsig-change-source", "codex") ]
                 && Req.network_header_injection_debug injection
                    = "NetworkHeaderInjectionToml { host: \
                       \"api.example.com\", methods: [\"POST\"], \
                       path_prefixes: [\"/console/v1\"], header_names: \
                       [\"x-statsig-change-source\"] }"
             | _ -> false)
         | _ -> false)
     | _ -> false);
  
  check "legacy_network_requirements_are_preserved_as_constraints_with_source"
    (match
       compose
         [
           {
             Req.source = Req.Legacy_managed_config_toml_from_mdm;
             contents =
               "[experimental_network]\nenabled = true\n\
                description = 'ignored legacy metadata'\n\
                allow_upstream_proxy = false\n\
                dangerously_allow_all_unix_sockets = true\n\
                allowed_domains = ['api.example.com', '*.openai.com']\n\
                review_domains = ['review.example.com', '*.review.example.com']\n\
                managed_allowed_domains_only = true\n\
                denied_domains = ['blocked.example.com']\n\
                allow_unix_sockets = ['/tmp/example.sock']\n\
                allow_local_binding = false\n";
             base_dir = None;
           };
         ]
     with
     | Ok (Some req) -> (
         match Req.network_requirements_of req with
         | Ok (Some network) ->
             network.Req.enabled = Some true
             && network.Req.allow_upstream_proxy = Some false
             && network.Req.dangerously_allow_all_unix_sockets = Some true
             && network.Req.managed_allowed_domains_only = Some true
             && network.Req.allow_local_binding = Some false
             && network.Req.domains
                = Some
                    [
                      ("*.openai.com", Req.Domain_allow);
                      ("api.example.com", Req.Domain_allow);
                      ("blocked.example.com", Req.Domain_deny);
                    ]
             && network.Req.unix_sockets
                = Some [ ("/tmp/example.sock", Req.Domain_allow) ]
             && network.Req.review_domains
                = Some [ "review.example.com"; "*.review.example.com" ]
         | _ -> false)
     | _ -> false);
  check "mixed_legacy_and_canonical_network_requirements_are_rejected"
    (composed_err_exact
       [
         layer "a"
           "[experimental_network]\nallowed_domains = ['api.example.com']\n\
            [experimental_network.domains]\n'*.openai.com' = 'allow'\n";
       ]
       "failed to parse requirements layer enterprise-managed \
        requirements Layer a (a): `domains` cannot be combined with \
        legacy `allowed_domains` or `denied_domains` in managed \
        network requirements"
    && composed_err_exact
         [
           layer "a"
             "[experimental_network]\nallow_unix_sockets = ['/tmp/example.sock']\n\
              [experimental_network.unix_sockets]\n'/tmp/another.sock' = 'allow'\n";
         ]
         "failed to parse requirements layer enterprise-managed \
         requirements Layer a (a): `unix_sockets` cannot be combined \
         with legacy `allow_unix_sockets` in managed network \
         requirements");
  
  check "network_permission_containers_project_allowed_and_denied_entries"
    (Req.network_allowed_domains
       [
         ("*.openai.com", Req.Domain_allow);
         ("api.example.com", Req.Domain_allow);
         ("blocked.example.com", Req.Domain_deny);
       ]
     = Some [ "*.openai.com"; "api.example.com" ]
    && Req.network_denied_domains
         [
           ("*.openai.com", Req.Domain_allow);
           ("api.example.com", Req.Domain_allow);
           ("blocked.example.com", Req.Domain_deny);
         ]
       = Some [ "blocked.example.com" ]
    && Req.network_denied_domains [ ("api.example.com", Req.Domain_allow) ]
       = None
    && Req.network_allow_unix_sockets
         [
           ("/tmp/example.sock", Req.Domain_allow);
           ("/tmp/ignored.sock", Req.Domain_deny);
         ]
       = [ "/tmp/example.sock" ]);
  check "deserialize_mcp_server_requirements"
    (let raw =
       parse
         "[mcp_servers.docs]\ndescription = 'ignored legacy field'\n\
          [mcp_servers.docs.identity]\ncommand = 'codex-mcp'\n\
          [mcp_servers.remote.identity]\nurl = 'https://example.com/mcp'\n"
     in
     Typed.validate_mcp_requirements ~source:Req.Unknown raw = Ok ()
     && Typed.decode_mcp_identity "docs"
          (Option.get (T.get_path [ "mcp_servers"; "docs" ] raw))
        = Ok (Typed.Legacy_command "codex-mcp")
     && Typed.decode_mcp_identity "remote"
          (Option.get (T.get_path [ "mcp_servers"; "remote" ] raw))
        = Ok (Typed.Legacy_url "https://example.com/mcp")
     (* round 20: McpServerRequirement / PluginMcpRequirements
        untagged identity shapes fail deserialize exactly; exact
        variants ignore extra keys, a regex expression is only a
        string until loader-side validation names the server *)
     && List.for_all
          (fun (src, message) -> invalid_exact src message)
          [
            ( "mcp_servers = 7\n",
              "invalid type: integer `7`, expected a map" );
            ( "[mcp_servers]\ndocs = 7\n",
              "invalid type: integer `7`, expected struct RawMcpServerRequirement" );
            ( "[mcp_servers.docs]\ndescription = 'x'\n",
              "missing field `identity`" );
            ( "[mcp_servers.docs]\nidentity = 7\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\ncommand = 7\nurl = 7\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\nexecutable = 'x'\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\nexecutable = 7\n\
               args = []\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\nexecutable = 'x'\n\
               args = []\nbogus = 1\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n\
               url = {match = 'bogus', value = 'x'}\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\nurl = {match = 'exact'}\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\nurl = {match = 'regex'}\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n\
               url = {match = 'exact', value = 'x', bogus = 1}\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ("plugins = 7\n", "invalid type: integer `7`, expected a map");
            ( "[plugins]\n'sample@test' = 7\n",
              "invalid type: integer `7`, expected struct PluginMcpRequirements" );
            ( "[plugins.'sample@test'.mcp_servers.sample]\n",
              "missing field `identity`" );
          ]
     && List.for_all valid
          [
            "[mcp_servers.docs.identity]\ncommand = 'x'\n\
             url = 'https://example.com'\nextra = 1\n";
            "[mcp_servers.docs.identity]\n\
             url = {match = 'regex', expression = '['}\n";
            "[plugins.'sample@test']\nfuture_field = 1\n";
          ]);
  check "deserialize_mcp_server_matcher_requirements"
    (let raw =
       parse
         "[mcp_servers.internal_mcp_proxy.identity]\n\
          command = { executable = 'company-cli', args = [\
          { match = 'exact', value = 'mcp' }, \
          { match = 'exact', value = 'proxy' }, \
          { match = 'exact', value = '--server' }, \
          { match = 'regex', expression = \
          '^https://[A-Za-z0-9-]+\\.mcp\\.internal\\.example\\.com(?::443)?(?:/.*)?$' }] }\n"
     in
     Typed.validate_mcp_requirements ~source:Req.Unknown raw = Ok ()
     &&
     match
       Typed.decode_mcp_identity "internal_mcp_proxy"
         (Option.get (T.get_path [ "mcp_servers"; "internal_mcp_proxy" ] raw))
     with
     | Ok
         (Typed.Matcher_command
            {
              executable = "company-cli";
              args =
                [
                  Typed.Exact "mcp";
                  Typed.Exact "proxy";
                  Typed.Exact "--server";
                  Typed.Regex expression;
                ];
            }) ->
         expression
         = "^https://[A-Za-z0-9-]+\\.mcp\\.internal\\.example\\.com(?::443)?(?:/.*)?$"
     | _ -> false);
  check "invalid_mcp_server_requirement_regex_reports_the_server_name_and_source"
    (match
       Typed.validate_mcp_requirements ~source:Req.Unknown
         (parse
            "[mcp_servers.broken_rule.identity]\n\
             url = { match = 'regex', expression = '[' }\n")
     with
    | Error e ->
        e
        = "invalid requirement for MCP server `broken_rule` (set by \
           <unspecified>): invalid regex `[`: regex parse error:\n    \
           [\n    ^\nerror: unclosed character class"
    | Ok () -> false);
  check "deserialize_plugin_mcp_server_requirements"
    (let contents =
       "[plugins.'sample@test'.mcp_servers.sample.identity]\n\
        command = 'sample-mcp'\n\
        [plugins.'remote@test'.mcp_servers.remote.identity]\n\
        url = 'https://example.com/mcp'\n"
     in
     let raw = parse contents in
     Typed.validate_mcp_requirements ~source:Req.Unknown raw = Ok ()
     && Typed.decode_mcp_identity "sample"
          (Option.get
             (T.get_path
                [ "plugins"; "sample@test"; "mcp_servers"; "sample" ]
                raw))
        = Ok (Typed.Legacy_command "sample-mcp")
     && Typed.decode_mcp_identity "remote"
          (Option.get
             (T.get_path
                [ "plugins"; "remote@test"; "mcp_servers"; "remote" ]
                raw))
        = Ok (Typed.Legacy_url "https://example.com/mcp")
     && (match
           compose
             [ { Req.source = Req.Unknown; contents; base_dir = None } ]
         with
        | Ok (Some req) -> Req.field_source req "plugins" = Req.Unknown
        | _ -> false));
  check "deserialize_plugin_mcp_server_matcher_requirement"
    (let raw =
       parse
         "[plugins.'sample@test'.mcp_servers.internal_proxy.identity]\n\
          command = { executable = 'company-cli', args = [\
          { match = 'exact', value = 'mcp' },\
          { match = 'regex', expression = '^https://[a-z]+\\.example\\.com$' }] }\n"
     in
     Typed.validate_mcp_requirements ~source:Req.Unknown raw = Ok ()
     && Typed.decode_mcp_identity "internal_proxy"
          (Option.get
             (T.get_path
                [ "plugins"; "sample@test"; "mcp_servers"; "internal_proxy" ]
                raw))
        = Ok
            (Typed.Matcher_command
               {
                 executable = "company-cli";
                 args =
                   [
                     Typed.Exact "mcp";
                     Typed.Regex "^https://[a-z]+\\.example\\.com$";
                   ];
               })
     && (match
           compose
             [
               {
                 Req.source = Req.Unknown;
                 contents =
                   "[plugins.'sample@test'.mcp_servers.internal_proxy.\
                    identity]\ncommand = { executable = 'company-cli', \
                    args = [{ match = 'exact', value = 'mcp' }] }\n";
                 base_dir = None;
               };
             ]
         with
        | Ok (Some req) -> Req.field_source req "plugins" = Req.Unknown
        | _ -> false));
  check "invalid_plugin_mcp_server_regex_reports_plugin_and_server_name"
    (match
       Typed.validate_mcp_requirements ~source:Req.Unknown
         (parse
            "[plugins.'sample@test'.mcp_servers.broken_rule.identity]\n\
             url = { match = 'regex', expression = '[' }\n")
     with
     | Error e ->
         e
         = "invalid requirement for MCP server \
            `sample@test/broken_rule` (set by <unspecified>): invalid \
            regex `[`: regex parse error:\n    [\n    ^\nerror: \
            unclosed character class"
     | Ok () -> false);

  check "deserialize_exec_policy_requirements"
    (match
       Typed.decode_exec_policy ~source:Req.Unknown
         (parse
            "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
             decision = 'forbidden' }]\n")
     with
     | Ok rules ->
         Typed.exec_policy_check rules [ "rm"; "-rf" ]
         = Some
             {
               Typed.matched_decision = "forbidden";
               matched_prefix = [ "rm" ];
               matched_justification = None;
             }
     | Error _ -> false);
  check "exec_policy_error_includes_requirement_source"
    (let source =
       Req.System_requirements_toml { file = "/req.toml" }
     in
     match
       Typed.decode_exec_policy ~source
         (parse "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }] }]\n")
     with
    | Error e ->
        e
        = Req.constraint_error_to_string
            (Req.Exec_policy_parse
               {
                 requirement_source = source;
                 reason =
                   "rules prefix_rule at index 0 is missing a decision";
               })
    | Ok _ -> false);
  check "composite_requirement_source_flattens_and_deduplicates_sources"
    (let mdm =
       Req.Mdm_managed_preferences
         { domain = "com.openai.codex"; key = "requirements_toml_base64" }
     in
     Req.composite_source
       [
         mdm;
         Req.Composite [ Req.Legacy_managed_config_toml_from_mdm; mdm ];
       ]
     = Req.Composite [ mdm; Req.Legacy_managed_config_toml_from_mdm ]);
  check "merge_unset_fields_copies_every_field_and_sets_sources"
    (let source = Req.Legacy_managed_config_toml_from_mdm in
     let other =
       parse
         "allowed_login_methods = ['chatgpt']\n\
          allowed_chatgpt_workspaces = ['managed-workspace']\n\
          cli_auth_credentials_store = 'keyring'\n\
          chatgpt_base_url = 'https://managed.example/backend-api/'\n\
          sqlite_home = '/tmp/managed-state'\n\
          unsafe_enforce_sqlite_journal_mode = true\n\
          log_dir = '/tmp/managed-logs'\n\
          model_catalog_json = '/tmp/managed-models.json'\n\
          model_provider = 'gateway'\nallowed_model_providers = []\n\
          check_for_update_on_startup = false\nallow_login_shell = false\n\
          allowed_approval_policies = ['untrusted', 'never']\n\
          allowed_approvals_reviewers = ['auto_review', 'user']\n\
          allowed_sandbox_modes = ['workspace-write', 'danger-full-access']\n\
          default_permissions = 'managed'\n\
          allowed_web_search_modes = ['cached', 'live']\n\
          allow_managed_hooks_only = true\n\
          allow_browser_and_computer_use = false\nallow_appshots = false\n\
          allow_local = false\nallow_remote_control = false\n\
          enforce_residency = 'us'\n\
          additional_developer_instructions = 'Follow the company policy.'\n\
          guardian_policy_config = 'Use the company-managed guardian policy.'\n\
          guardian_extra_policy = 'Use the company-managed extra policy.'\n\
          [feedback]\nenabled = false\n\
          [allowed_permission_profiles]\nmanaged = true\n\
          [computer_use]\nallow_locked_computer_use = false\n\
          allow_persistent_approval = false\n\
          [browser_use]\nallow_history_access = false\n\
          disable_auto_review = true\n\
          [windows]\nallowed_sandbox_implementations = ['elevated']\n\
          require_mxc = true\n\
          [feature_requirements]\npersonality = true\n\
          [[workspace_announcements]]\nid = 'maintenance'\n\
          message = 'Scheduled maintenance on Friday.'\n\
          [otel]\nenvironment = 'managed'\n\
          [auto_review]\nrequired_on_models = ['managed-model']\n\
          [models.new_thread]\nmodel = 'managed-model'\n\
          model_reasoning_effort = 'medium'\nservice_tier = 'fast'\n"
     in
     let sourced = Typed.merge_unset_fields [] ~source other in
     let keys = List.map (fun (k, _, _) -> k) sourced in
     List.length sourced = List.length keys
     && List.for_all
          (fun key ->
            match Typed.field_of sourced key with
            | Some (_, field_source) -> field_source = source
            | None -> false)
          keys
     && List.for_all (fun key -> List.mem key keys)
          [
            "allowed_login_methods"; "allowed_chatgpt_workspaces";
            "cli_auth_credentials_store"; "chatgpt_base_url"; "sqlite_home";
            "unsafe_enforce_sqlite_journal_mode"; "log_dir";
            "model_catalog_json"; "model_provider";
            "allowed_model_providers"; "check_for_update_on_startup";
            "allow_login_shell"; "feedback"; "allowed_approval_policies";
            "allowed_approvals_reviewers"; "allowed_sandbox_modes";
            "allowed_permission_profiles"; "default_permissions";
            "allowed_web_search_modes"; "allow_managed_hooks_only";
            "allow_browser_and_computer_use"; "allow_appshots";
            "allow_local"; "allow_remote_control"; "computer_use";
            "browser_use"; "windows"; "feature_requirements";
            "workspace_announcements"; "otel"; "enforce_residency";
            "auto_review"; "models"; "additional_developer_instructions";
            "guardian_policy_config"; "guardian_extra_policy";
          ]
     && into_get [ "allowed_approval_policies" ] sourced
        = Some (T.Array [ T.String "untrusted"; T.String "never" ])
     && into_get [ "browser_use"; "disable_auto_review" ] sourced
        = Some (T.Boolean true)
     && into_get [ "windows"; "require_mxc" ] sourced
        = Some (T.Boolean true)
     && into_get [ "models"; "new_thread"; "service_tier" ] sourced
        = Some (T.String "fast")
     && into_get [ "guardian_extra_policy" ] sourced
        = Some (T.String "Use the company-managed extra policy."));
  check "merge_unset_fields_fills_missing_values"
    (let source =
       Req.Mdm_managed_preferences
         { domain = "com.codex"; key = "allowed_approval_policies" }
     in
     let sourced =
       Typed.merge_unset_fields [] ~source
         (parse "allowed_approval_policies = ['on-request']\n")
     in
     sourced
     = [
         ( "allowed_approval_policies",
           T.Array [ T.String "on-request" ],
           source );
       ]);
  check "merge_unset_fields_does_not_overwrite_existing_values"
    (let existing_source = Req.Legacy_managed_config_toml_from_mdm in
     let populated =
       Typed.merge_unset_fields [] ~source:existing_source
         (parse
            "unsafe_enforce_sqlite_journal_mode = true\n\
             allowed_approval_policies = ['never']\n\
             guardian_extra_policy = 'Use the managed extra policy.'\n")
     in
     let merged =
       Typed.merge_unset_fields populated
         ~source:
           (Req.Mdm_managed_preferences
              { domain = "com.codex"; key = "allowed_approval_policies" })
         (parse
            "unsafe_enforce_sqlite_journal_mode = false\n\
             allowed_approval_policies = ['on-request']\n\
             guardian_extra_policy = 'Use the lower-priority extra policy.'\n")
     in
     merged = populated
     && into_get [ "unsafe_enforce_sqlite_journal_mode" ] merged
        = Some (T.Boolean true)
     && into_get [ "allowed_approval_policies" ] merged
        = Some (T.Array [ T.String "never" ])
     && into_get [ "guardian_extra_policy" ] merged
        = Some (T.String "Use the managed extra policy."));

  check "merge_unset_fields_ignores_blank_guardian_override"
    (let blank =
       "guardian_policy_config = \"   \\n\\t\"\n\
        guardian_extra_policy = \"   \\n\\t\"\n"
     in
     let system =
       "guardian_policy_config = 'Use the system guardian policy.'\n\
        guardian_extra_policy = 'Use the system extra policy.'\n"
     in
     let sourced =
       Typed.merge_unset_fields
         (Typed.merge_unset_fields []
            ~source:Req.Legacy_managed_config_toml_from_mdm (parse blank))
         ~source:(Req.System_requirements_toml { file = "/req.toml" })
         (parse system)
     in
     into_get [ "guardian_policy_config" ] sourced
     = Some (T.String "Use the system guardian policy.")
     && into_get [ "guardian_extra_policy" ] sourced
        = Some (T.String "Use the system extra policy.")
     && List.mem
          ( "guardian_policy_config",
            T.String "Use the system guardian policy.",
            Req.System_requirements_toml { file = "/req.toml" } )
          sourced
     && List.mem
          ( "guardian_extra_policy",
            T.String "Use the system extra policy.",
            Req.System_requirements_toml { file = "/req.toml" } )
          sourced);
  check "deserialize_apps_requirements"
    (let src = "[apps.connector_123123]\nenabled = false\n" in
     valid src
     && canon (parse src)
        = canon
            (T.Table
               [
                 ( "apps",
                   T.Table
                     [
                       ( "connector_123123",
                         T.Table [ ("enabled", T.Boolean false) ] );
                     ] );
               ])
     && get [ "apps"; "connector_123123"; "tools" ] src = None
     && invalid_exact "[apps.gmail]\nenabled = 'no'\n"
          "invalid type: string \"no\", expected a boolean for `apps.gmail.enabled`"
     && List.for_all valid
          [
            "[apps.gmail]\nfuture_key = true\n";
            "[apps.gmail.tools.search]\nfuture_key = true\n";
          ]
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "[apps]\ngmail = 1\n",
              "invalid type: integer `1`, expected a table for `apps.gmail`" );
            ( "[apps.gmail]\ntools = 1\n",
              "invalid type: integer `1`, expected a table for `apps.gmail.tools`" );
            ( "[apps.gmail.tools]\nsearch = 1\n",
              "invalid type: integer `1`, expected a table for \
               `apps.gmail.tools.search`" );
            ( "[apps.gmail.tools.search.analytics_result_source]\n\
               format = 'bogus'\ntype = 'message_room'\n",
              "unknown variant `bogus` for \
               `analytics_result_source.format`, expected \
               `detailed_message_search_v1`" );
          ]);
  check "deserialize_apps_tool_requirements"
    (let src =
       "[apps.connector_123123.tools.'calendar/list_events']\n\
        approval_mode = 'approve'\n"
     in
     valid src
     && get
          [ "apps"; "connector_123123"; "tools"; "calendar/list_events";
            "approval_mode" ]
          src
        = Some (T.String "approve")
     && get [ "apps"; "connector_123123"; "enabled" ] src = None
     && get
          [ "apps"; "connector_123123"; "tools"; "calendar/list_events";
            "analytics_result_source" ]
          src
        = None
     && not (empty src)
     && invalid_exact "[apps.gmail.tools.search]\napproval_mode = 'maybe'\n"
          "unknown variant `maybe`, expected one of `auto`, `prompt`, \
           `writes`, `approve`"
     && invalid_exact "[apps.gmail.tools.search]\napproval_mode = 1\n"
          "invalid type for `apps.gmail.tools.search.approval_mode`, \
           expected a string");
  check "app_tool_result_source_requirements_parse_and_merge"
    (let rule format source_type =
       Printf.sprintf
         "[apps.connector_123123.tools.'messages/search'.\
          analytics_result_source]\nformat = '%s'\ntype = '%s'\n"
         format source_type
     in
     let apps_of src =
       Option.value (T.get "apps" (parse src)) ~default:(T.Table [])
     in
     let source = apps_of (rule "detailed_message_search_v1" "message_room") in
     valid (rule "detailed_message_search_v1" "message_room")
     && not (empty (rule "detailed_message_search_v1" "message_room"))
     && List.for_all
          (fun higher ->
            let merged =
              match higher with
              | None -> Typed.merge_apps_descending source source
              | Some (format, source_type) ->
                  Typed.merge_apps_descending
                    (apps_of (rule format source_type))
                    source
            in
            let expected_format, expected_type =
              match higher with
              | None -> ("detailed_message_search_v1", "message_room")
              | Some pair -> pair
            in
            T.get_path
              [ "connector_123123"; "tools"; "messages/search";
                "analytics_result_source"; "format" ]
              merged
            = Some (T.String expected_format)
            && T.get_path
                 [ "connector_123123"; "tools"; "messages/search";
                   "analytics_result_source"; "type" ]
                 merged
               = Some (T.String expected_type))
          [
            None;
            Some ("unsupported", "other_resource");
            Some ("detailed_message_search_v1", "other_resource");
          ]
     && not
          (valid
             "[apps.connector_123123.tools.'messages/search'.\
              analytics_result_source]\n\
              format = 'detailed_message_search_v1'\n")
     && not
          (valid
             "[apps.connector_123123.tools.'messages/search'.\
              analytics_result_source]\ntype = 'message_room'\n"));
  let apps_merge base incoming =
    Typed.merge_apps_descending (parse base) (parse incoming)
  in
  check "merge_app_requirements_descending_unions_distinct_apps"
    (apps_merge "connector_high = { enabled = false }\n"
       "connector_low = { enabled = true }\n"
     = parse
         "connector_high = { enabled = false }\n\
          connector_low = { enabled = true }\n");
  check "merge_app_requirements_descending_prefers_false_from_lower_precedence"
    (apps_merge "connector_123123 = { enabled = true }\n"
       "connector_123123 = { enabled = false }\n"
     = parse "connector_123123 = { enabled = false }\n");
  check "merge_app_requirements_descending_keeps_higher_true_when_lower_is_unset"
    (apps_merge "connector_123123 = { enabled = true }\n"
       "connector_123123 = {}\n"
     = parse "connector_123123 = { enabled = true }\n");

  check "merge_app_requirements_descending_uses_lower_value_when_higher_missing"
    (apps_merge "" "connector_123123 = { enabled = true }\n"
     = parse "connector_123123 = { enabled = true }\n");
  check "merge_app_requirements_descending_preserves_higher_false_when_lower_missing_app"
    (apps_merge "connector_123123 = { enabled = false }\n" ""
     = parse "connector_123123 = { enabled = false }\n");

  check "merge_app_requirements_descending_preserves_higher_tool_approval_mode"
    (apps_merge
       "connector_123123 = { tools = { 'calendar/list_events' = { \
        approval_mode = 'approve' } } }\n"
       "connector_123123 = { tools = { 'calendar/list_events' = { \
        approval_mode = 'prompt' } } }\n"
     = parse
         "connector_123123 = { tools = { 'calendar/list_events' = { \
          approval_mode = 'approve' } } }\n");
  check "merge_app_requirements_descending_uses_lower_tool_approval_when_higher_missing"
    (apps_merge "connector_123123 = {}\n"
       "connector_123123 = { tools = { 'calendar/list_events' = { \
        approval_mode = 'approve' } } }\n"
     = parse
         "connector_123123 = { tools = { 'calendar/list_events' = { \
          approval_mode = 'approve' } } }\n");

  check "merge_unset_fields_merges_apps_across_sources_with_enabled_evaluation"
    (let higher =
       Typed.merge_unset_fields []
         ~source:Req.Legacy_managed_config_toml_from_mdm
         (parse
            "[apps.connector_high]\nenabled = true\n\
             [apps.connector_shared]\nenabled = true\n")
     in
     let merged =
       Typed.merge_unset_fields higher
         ~source:
           (Req.Mdm_managed_preferences
              { domain = "com.openai.codex"; key = "requirements_toml_base64" })
         (parse
            "[apps.connector_low]\nenabled = false\n\
             [apps.connector_shared]\nenabled = false\n")
     in
     into_get [ "apps"; "connector_high"; "enabled" ] merged
     = Some (T.Boolean true)
     && into_get [ "apps"; "connector_low"; "enabled" ] merged
        = Some (T.Boolean false)
     (* enabled evaluation: a lower disable wins over a higher enable *)
     && into_get [ "apps"; "connector_shared"; "enabled" ] merged
        = Some (T.Boolean false)
     && (match
           List.find_opt (fun (k, _, _) -> k = "apps") merged
         with
        | Some (_, _, source) ->
            source = Req.Legacy_managed_config_toml_from_mdm
        | None -> false));


  check "merge_unset_fields_apps_empty_higher_source_does_not_block_lower_disables"
    (let merged =
       Typed.merge_unset_fields
         (Typed.merge_unset_fields []
            ~source:Req.Legacy_managed_config_toml_from_mdm
            (parse "[apps]\n"))
         ~source:Req.Legacy_managed_config_toml_from_mdm
         (parse "[apps.connector_123123]\nenabled = false\n")
     in
     into_get [ "apps"; "connector_123123"; "enabled" ] merged
     = Some (T.Boolean false)
     && into_get [ "apps" ] merged
        = Some
            (T.Table
               [
                 ( "connector_123123",
                   T.Table [ ("enabled", T.Boolean false) ] );
               ]));


  check "constraint_error_includes_requirement_source"
    (let source_location =
       Req.System_requirements_toml { file = "/etc/codex/requirements.toml" }
     in
     match
       compose
         [
           {
             Req.source = source_location;
             contents =
               "allowed_approval_policies = ['on-request']\n\
                allowed_approvals_reviewers = ['auto_review']\n\
                allowed_sandbox_modes = ['read-only']\n";
             base_dir = None;
           };
         ]
     with
     | Ok (Some req) -> (
         match Req.constrained_requirements_of req with
         | Ok constrained ->
             let invalid field candidate allowed = function
               | Error
                   (Req.Invalid_value
                      {
                        field_name;
                        candidate = actual_candidate;
                        allowed = actual_allowed;
                        requirement_source;
                      }) ->
                   field_name = field && actual_candidate = candidate
                   && actual_allowed = allowed
                   && requirement_source = source_location
               | _ -> false
             in
             invalid "approval_policy" "Never" "[OnRequest]"
               (Req.constrained_can_set
                  constrained.Req.approval_policy.Req.constrained Ty.Never)
             && invalid "sandbox_mode" "DangerFullAccess" "[ReadOnly]"
                  (Req.constrained_can_set
                     constrained.Req.sandbox_mode.Req.constrained
                     Ty.Danger_full_access)
             && invalid "approvals_reviewer" "User" "[AutoReview]"
                  (Req.constrained_can_set
                     constrained.Req.approvals_reviewer.Req.constrained
                     Ty.User)
         | Error _ -> false)
     | _ -> false);

  check "constraint_error_includes_composite_requirement_source"
    (let source_location =
       Req.composite_source
         [
           Req.Mdm_managed_preferences
             {
               domain = "com.openai.codex";
               key = "requirements_toml_base64";
             };
           Req.Legacy_managed_config_toml_from_mdm;
         ]
     in
     let sourced =
       Typed.merge_unset_fields [] ~source:source_location
         (parse "allowed_approval_policies = ['on-request']\n")
     in
     let field_source =
       match sourced with
       | [ ("allowed_approval_policies", _, source) ] -> source
       | _ -> Req.Unknown
     in
     field_source = source_location
     &&
     match
       Req.decode_requirements ~source:field_source
         (Typed.into_toml sourced)
     with
     | Ok req -> (
         match Req.constrained_requirements_of req with
         | Ok constrained ->
             Req.constrained_can_set
               constrained.Req.approval_policy.Req.constrained Ty.Never
             = Error
                 (Req.Invalid_value
                    {
                      field_name = "approval_policy";
                      candidate = "Never";
                      allowed = "[OnRequest]";
                      requirement_source = source_location;
                    })
         | Error _ -> false)
     | Error _ -> false);
  check "constrained_fields_store_requirement_source"
    (let source = Req.Legacy_managed_config_toml_from_mdm in
     let sourced =
       Typed.merge_unset_fields [] ~source
         (parse
            "allowed_approval_policies = ['on-request']\n\
             allowed_approvals_reviewers = ['auto_review']\n\
             allowed_sandbox_modes = ['read-only']\n\
             allowed_web_search_modes = ['cached']\n\
             enforce_residency = 'us'\n[features]\npersonality = true\n")
     in
     (* exact sourced fields: the [features] table is stored under
        feature_requirements, every constrained field keeps the
        legacy-MDM source (no alias fallback) *)
     List.map
       (fun (field, value, field_source) -> (field, value, field_source))
       sourced
     = [
         ( "allowed_approval_policies",
           T.Array [ T.String "on-request" ],
           source );
         ( "allowed_approvals_reviewers",
           T.Array [ T.String "auto_review" ],
           source );
         ("allowed_sandbox_modes", T.Array [ T.String "read-only" ], source);
         ("allowed_web_search_modes", T.Array [ T.String "cached" ], source);
         ("enforce_residency", T.String "us", source);
         ( "feature_requirements",
           T.Table [ ("personality", T.Boolean true) ],
           source );
       ]);

  check "merge_unset_fields_does_not_overwrite_existing_hooks"
    (let hooks_src dir =
       Printf.sprintf
         "[hooks]\nmanaged_dir = '%s'\n[[hooks.PreToolUse]]\n\
          matcher = '^Bash$'\n[[hooks.PreToolUse.hooks]]\n\
          type = 'command'\ncommand = 'python3 %s/pre.py'\n"
         dir dir
     in
     let sourced =
       Typed.merge_unset_fields
         (Typed.merge_unset_fields []
            ~source:Req.Legacy_managed_config_toml_from_mdm
            (parse (hooks_src "/cloud/hooks")))
         ~source:(Req.System_requirements_toml { file = "/req.toml" })
         (parse (hooks_src "/system/hooks"))
     in
     into_get [ "hooks"; "managed_dir" ] sourced
     = Some (T.String "/cloud/hooks")
     && List.exists
          (fun (key, _value, source) ->
            key = "hooks"
            && source = Req.Legacy_managed_config_toml_from_mdm)
          sourced)

(* ---------- mcp_requirements_tests ---------- *)

let identity src =
  Typed.decode_mcp_identity "s" (parse src)

let () =
  check "only_the_host_can_supply_the_url_for_proxied_http_requirements"
    (let module Mcp = Codex_config.Codex_config_mcp in
     let upstream = "https://docs.example.com/mcp" in
     let proxy = "https://proxy.example.com/mcp" in
     match
       Mcp.decode_mcp_server "s"
         (parse
            (Printf.sprintf "url = '%s'\nupstream_url = '%s'\n" proxy
               upstream))
     with
     | Error _ -> false
     | Ok server ->
         let identity url =
           Mcp.Requirement_identity (Mcp.Identity_url { url })
         in
         let prefix =
           Mcp.Requirement_url
             (Mcp.Prefix { value = "https://docs.example.com/" })
         in
         server.Mcp.upstream_url = None
         && Mcp.matches_requirement server (identity proxy)
         && not (Mcp.matches_requirement server (identity upstream))
         && not (Mcp.matches_requirement server prefix)
         &&
         let hosted = { server with Mcp.upstream_url = Some upstream } in
         Mcp.matches_requirement hosted (identity upstream)
         && Mcp.matches_requirement hosted prefix
         && not (Mcp.matches_requirement hosted (identity proxy))
         && Mcp.mcp_server_to_toml_value hosted
            = Mcp.mcp_server_to_toml_value server
         && Mcp.mcp_server_debug hosted
            = "McpServerConfig { transport: StreamableHttp { url: \
               \"https://proxy.example.com/mcp\" }, enabled: true, \
               required: false, supports_parallel_tool_calls: false, \
               oauth: None, upstream_url: Some(<redacted>) }");
  check "command_matcher_matches_exact_positional_arguments"
    (match
       identity
         "[identity]\ncommand = { executable = 'company-cli', args = [\
          { match = 'exact', value = 'mcp' }, \
          { match = 'regex', expression = 'https://[a-z]+\\.example\\.com' }] }\n"
     with
    | Ok id ->
        Typed.mcp_identity_matches id ~command:(Some "company-cli")
          ~args:[ "mcp"; "https://pricing.example.com" ] ~url:None
        && not
             (Typed.mcp_identity_matches id ~command:(Some "company-cli")
                ~args:[ "https://pricing.example.com"; "mcp" ] ~url:None)
        && not
             (Typed.mcp_identity_matches id ~command:(Some "company-cli")
                ~args:[ "mcp"; "https://pricing.example.com"; "--verbose" ]
                ~url:None)
        && not
             (Typed.mcp_identity_matches id
                ~command:(Some "/usr/local/bin/company-cli")
                ~args:[ "mcp"; "https://pricing.example.com" ] ~url:None)
    | Error _ -> false);
  check "regex_matcher_requires_a_full_value_match"
    (Typed.matcher_matches (Typed.Regex "mcp") "mcp"
    && not (Typed.matcher_matches (Typed.Regex "mcp") "mcp-proxy")
    && not (Typed.matcher_matches (Typed.Regex "mcp") "prefix-mcp")
    && not (Typed.matcher_matches (Typed.Regex "mcp") "")
    && Typed.matcher_matches (Typed.Regex "mcp.*") "mcp-proxy"
    && Typed.matcher_matches (Typed.Regex ".*mcp") "prefix-mcp");
  check "regex_matcher_allows_a_later_alternative_to_match_the_full_value"
    (Typed.matcher_matches
       (Typed.Regex "https://api\\.example\\.com|https://api\\.example\\.com/mcp")
       "https://api.example.com/mcp");

  check "regex_matcher_validation_rejects_expression_that_cannot_be_wrapped"
    (match
       Mcp.validate_value_matcher
         (Mcp.Regex { expression = "(?x)mcp # trailing comment" })
     with
     | Error e ->
         e
         = "regex `(?x)mcp # trailing comment` cannot be used for \
            full-value matching: regex parse error:\n    \
            \\A(?:(?x)mcp # trailing comment)\\z\n      ^\nerror: \
            unclosed group"
     | Ok () -> false);
  check "legacy_command_identity_keeps_ignoring_arguments"
    (match identity "[identity]\ncommand = 'company-cli'\n" with
    | Ok id ->
        Typed.mcp_identity_matches id ~command:(Some "company-cli")
          ~args:[ "any"; "arguments"; "remain"; "allowed" ] ~url:None
        && not
             (Typed.mcp_identity_matches id ~command:(Some "different-cli")
                ~args:[] ~url:None)
    | Error _ -> false);
  check "requirement_deserializes_command_and_url_matcher_shapes"
    (identity
       "[identity]\ncommand = { executable = 'company-cli', args = [\
        { match = 'exact', value = 'mcp' }, \
        { match = 'regex', expression = '^https://[a-z]+\\.example\\.com$' }] }\n"
     = Ok
         (Typed.Matcher_command
            {
              executable = "company-cli";
              args =
                [
                  Typed.Exact "mcp";
                  Typed.Regex "^https://[a-z]+\\.example\\.com$";
                ];
            })
    && identity
         "[identity]\nurl = { match = 'prefix', value = 'https://mcp.example.com/' }\n"
       = Ok (Typed.Matcher_url (Typed.Prefix "https://mcp.example.com/")));
  check "requirement_rejects_matchers_outside_identity"
    (List.for_all
       (fun contents ->
         match identity contents with
         | Error e -> e = "missing field `identity`"
         | Ok _ -> false)
       [
         "command = 'company-cli'\n";
         "command = { executable = 'company-cli', args = [] }\n";
         "url = { match = 'prefix', value = 'https://mcp.example.com/' }\n";
       ]);
  check "matcher_identity_rejects_unknown_fields"
    (List.for_all
       (fun (contents, expected) -> identity contents = Error expected)
       [
         ( "[identity]\nunknown = 'value'\n\
            command = { executable = 'company-cli', args = [] }\n",
           "data did not match any variant of untagged enum \
            RawMcpServerIdentity" );
         ( "[identity]\ncommand = { executable = 'company-cli', args = [], \
            unknown = 'value' }\n",
           "data did not match any variant of untagged enum \
            RawMcpServerIdentity" );
       ]
     && identity
          "[identity]\ncommand = { executable = 'company-cli', \
           args = [] }\n"
        = Ok
            (Typed.Matcher_command
               { executable = "company-cli"; args = [] }));
  check "identity_requirement_keeps_ignoring_unrelated_sibling_fields"
    (identity "unrelated = 'ignored'\n[identity]\ncommand = 'company-cli'\n"
     = Ok (Typed.Legacy_command "company-cli"))

(* ---------- requirements_exec_policy_tests ---------- *)

let exec_rules src =
  Typed.decode_exec_policy ~source:Req.Unknown (parse src)

let () =
  check "parses_single_prefix_rule_from_raw_toml"
    (exec_rules
       "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
        decision = 'forbidden' }]\n"
     = Ok
         [
           {
             Typed.pattern = [ "rm" ];
             decision = "forbidden";
             justification = None;
           };
         ]
     && Typed.decode_exec_policy_toml
          (parse
             "prefix_rules = [{ pattern = [{ token = 'rm' }], \
              decision = 'forbidden' }]\n")
        = Ok
            [
              {
                Typed.canonical_matching = false;
                toml_pattern =
                  [ { Typed.token = Some "rm"; any_of = None } ];
                toml_decision = Some "forbidden";
                toml_justification = None;
              };
            ]);

  check "parses_multiple_prefix_rules_from_raw_toml"
    (Typed.decode_exec_policy_toml
       (parse
          "prefix_rules = [{ pattern = [{ token = 'rm' }], decision = \
           'forbidden' }, { pattern = [{ token = 'git' }, { any_of = \
           ['push', 'commit'] }], decision = 'prompt', justification = \
           'review changes before push or commit' }]\n")
     = Ok
         [
           {
             Typed.canonical_matching = false;
             toml_pattern = [ { Typed.token = Some "rm"; any_of = None } ];
             toml_decision = Some "forbidden";
             toml_justification = None;
           };
           {
             Typed.canonical_matching = false;
             toml_pattern =
               [
                 { Typed.token = Some "git"; any_of = None };
                 { Typed.token = None; any_of = Some [ "push"; "commit" ] };
               ];
             toml_decision = Some "prompt";
             toml_justification = Some "review changes before push or commit";
           };
         ]);
  check "converts_rules_toml_into_internal_policy_representation"
    (match
       exec_rules
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
          decision = 'forbidden' }]\n"
     with
    | Ok rules -> (
        rules
        = [
            {
              Typed.pattern = [ "rm" ];
              decision = "forbidden";
              justification = None;
            };
          ]
        &&
        match Typed.exec_policy_check rules [ "rm"; "-rf"; "/tmp" ] with
        | Some evaluation ->
            evaluation.Typed.matched_decision = "forbidden"
            && evaluation.Typed.matched_prefix = [ "rm" ]
            && evaluation.Typed.matched_justification = None
        | None -> false)
    | Error _ -> false);
  check "head_any_of_expands_into_multiple_program_rules"
    (match
       exec_rules
         "[rules]\nprefix_rules = [{ pattern = [{ any_of = ['git', 'hg'] }, \
          { token = 'status' }], decision = 'prompt' }]\n"
     with
     | Ok rules ->
         List.map (fun r -> r.Typed.pattern) rules
         = [ [ "git"; "status" ]; [ "hg"; "status" ] ]
         && List.for_all
              (fun tokens ->
                match Typed.exec_policy_check rules tokens with
                | Some evaluation ->
                    evaluation.Typed.matched_decision = "prompt"
                    && evaluation.Typed.matched_prefix = tokens
                    && evaluation.Typed.matched_justification = None
                | None -> false)
              [ [ "git"; "status" ]; [ "hg"; "status" ] ]
         && Typed.exec_policy_check rules [ "git"; "push" ] = None
         && Typed.exec_policy_check rules [ "svn"; "status" ] = None
     | Error _ -> false);

  check "missing_decision_is_rejected"
    (match
       exec_rules
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }] }]\n"
     with
     | Error e ->
         e
         = "invalid rules in requirements (set by <unspecified>): rules \
            prefix_rule at index 0 is missing a decision"
     | Ok _ -> false);
  check "allow_decision_is_rejected"
    (match
       exec_rules
         "[rules]\nprefix_rules = [{ pattern = [{ token = 'rm' }], \
          decision = 'allow' }]\n"
     with
    | Error e ->
        e
        = "invalid rules in requirements (set by <unspecified>): rules \
           prefix_rule at index 0 has decision 'allow', which is not \
           permitted in requirements.toml: Codex merges these rules \
           with other config and uses the most restrictive result (use \
           'prompt', 'prompt-user', or 'forbidden')"
    | Ok _ -> false);
  check "empty_prefix_rules_is_rejected"
    (match exec_rules "[rules]\nprefix_rules = []\n" with
     | Error e ->
         e
         = "invalid rules in requirements (set by <unspecified>): rules \
            prefix_rules cannot be empty"
     | Ok _ -> false
  (* round 20: RequirementsExecPolicyToml deserialize shapes;
     empty/missing-decision/allow stay to_policy errors, so they
     remain deserialize-valid here *)
  && List.for_all
       (fun (src, message) -> invalid_exact src message)
       [
         ("rules = 7\n", "invalid type: integer `7`, expected a table for `rules`");
         ("[rules]\n", "missing field `prefix_rules` in rules");
         ( "[rules]\nprefix_rules = 7\n",
           "invalid type for `rules.prefix_rules`, expected a list" );
         ( "[rules]\nprefix_rules = [7]\n",
           "invalid type: integer `7`, expected a table for `rules.prefix_rules`" );
         ( "[rules]\nprefix_rules = [{decision = 'forbidden'}]\n",
           "missing field `pattern` in rules.prefix_rules" );
         ( "[rules]\nprefix_rules = [{pattern = 'rm'}]\n",
           "invalid type for `rules.prefix_rules.pattern`, expected a list" );
         ( "[rules]\nprefix_rules = [{pattern = [7]}]\n",
           "invalid type: integer `7`, expected a table for \
            `rules.prefix_rules.pattern`" );
         ( "[rules]\nprefix_rules = [{pattern = [{token = 7}]}]\n",
           "invalid type: integer `7`, expected a string for \
            `rules.prefix_rules.pattern.token`" );
         ( "[rules]\nprefix_rules = [{pattern = [{any_of = [1]}]}]\n",
           "invalid type: integer `1`, expected a string for \
            `rules.prefix_rules.pattern.any_of`" );
         ( "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}], \
            canonical_matching = 'yes'}]\n",
           "invalid type: string \"yes\", expected a boolean for \
            `rules.prefix_rules.canonical_matching`" );
         ( "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}], \
            justification = 7}]\n",
           "invalid type: integer `7`, expected a string for \
            `rules.prefix_rules.justification`" );
         ( "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}], \
            decision = 'bogus'}]\n",
           "unknown variant `bogus` for `rules.prefix_rules.decision`, \
            expected `allow`, `prompt`, `prompt-user`, `forbidden`" );
         ( "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}], \
            decision = 7}]\n",
           "invalid type: integer `7`, expected a string for \
            `rules.prefix_rules.decision`" );
       ]
  && List.for_all valid
       [
         "[rules]\nprefix_rules = []\n";
         "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}]}]\n";
         "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}], \
          decision = 'allow', future_field = 1}]\n";
       ])

(* ---------- requirements_layers/policy_tests ---------- *)

let () =

  check "network_maps_use_regular_toml_merge"
    (let low =
       "[experimental_network.domains]\n'example.com' = 'deny'\n\
        'low.example.com' = 'deny'\n'internal.example.com' = 'allow'\n\
        'PROTECTED.TEST.' = 'deny'\n\
        [experimental_network.unix_sockets]\n'/tmp/shared.sock' = 'deny'\n\
        '/tmp/low.sock' = 'allow'\n'/tmp/admin.sock' = 'allow'\n"
     in
     let high =
       "[experimental_network.domains]\n'example.com' = 'allow'\n\
        'high.example.com' = 'allow'\n'internal.example.com' = 'deny'\n\
        'protected.test' = 'allow'\n\
        [experimental_network.unix_sockets]\n'/tmp/shared.sock' = 'allow'\n\
        '/tmp/high.sock' = 'allow'\n'/tmp/admin.sock' = 'deny'\n"
     in
     let layers = [ layer "low" low; layer "high" high ] in
     let dom d = composed_get [ "permissions"; "network"; "domains"; d ] layers in
     let sock s =
       composed_get [ "permissions"; "network"; "unix_sockets"; s ] layers
     in
     dom "example.com" = Some (T.String "allow")
     && dom "high.example.com" = Some (T.String "allow")
     && dom "internal.example.com" = Some (T.String "deny")
     && dom "low.example.com" = Some (T.String "deny")
     && dom "PROTECTED.TEST." = Some (T.String "deny")
     && dom "protected.test" = Some (T.String "allow")
     && sock "/tmp/admin.sock" = Some (T.String "deny")
     && sock "/tmp/high.sock" = Some (T.String "allow")
     && sock "/tmp/low.sock" = Some (T.String "allow")
     && sock "/tmp/shared.sock" = Some (T.String "allow"));
  check "network_aliases_merge_with_layer_precedence_and_sources"
    (List.for_all
       (fun (low_key, high_key) ->
         let layers =
           [
             layer "low"
               (Printf.sprintf
                  "[%s]\nenabled = true\nallow_local_binding = false\n\
                   [%s.domains]\n'low.example.com' = 'allow'\n\
                   'shared.example.com' = 'allow'\n"
                  low_key low_key);
             layer "high"
               (Printf.sprintf
                  "[%s]\nenabled = false\nallow_upstream_proxy = true\n\
                   [%s.domains]\n'high.example.com' = 'allow'\n\
                   'shared.example.com' = 'deny'\n"
                  high_key high_key);
           ]
         in
         composed_get [ "network"; "enabled" ] layers
         = Some (T.Boolean false)
         && composed_get [ "network"; "allow_local_binding" ] layers
            = Some (T.Boolean false)
         && composed_get [ "network"; "allow_upstream_proxy" ] layers
            = Some (T.Boolean true)
         && composed_get [ "network"; "domains"; "low.example.com" ] layers
            = Some (T.String "allow")
         && composed_get [ "network"; "domains"; "high.example.com" ] layers
            = Some (T.String "allow")
         && composed_get [ "network"; "domains"; "shared.example.com" ]
              layers
            = Some (T.String "deny")
         && composed_get
              [ "permissions"; "network"; "domains"; "shared.example.com" ]
              layers
            = Some (T.String "deny"))
       [
         ("network_proxy", "experimental_network");
         ("experimental_network", "network_proxy");
       ]);


  check "list_replacements_preserve_unrelated_keyed_hosts"
    (let old =
       "allowed_domains = ['old.test']\ndenied_domains = ['retired.test']\n"
     in
     let mirror = "[network_proxy]\n" ^ old ^ "[permissions.network]\n" ^ old in
     let cloud =
       "[permissions.network]\ndangerously_allow_all_unix_sockets = true\n"
     in
     let device =
       "[experimental_network]\nallowed_domains = ['new.test']\n\
        denied_domains = ['shared.test']\n"
     in
     List.for_all
       (fun (domains, allowed) ->
         let layers =
           [
             layer "old" mirror;
             layer "cloud" (cloud ^ "domains = " ^ domains ^ "\n");
             layer "device" device;
           ]
         in
         composed_get
           [ "permissions"; "network"; "dangerously_allow_all_unix_sockets" ]
           layers
         = Some (T.Boolean true)
         && List.for_all
              (fun host ->
                composed_get
                  [ "permissions"; "network"; "domains"; host ] layers
                = Some (T.String "allow"))
              allowed
         && composed_get
              [ "permissions"; "network"; "domains"; "shared.test" ] layers
            = Some (T.String "deny")
         && composed_get
              [ "permissions"; "network"; "domains"; "old.test" ] layers
            = None
         && composed_get
              [ "permissions"; "network"; "domains"; "retired.test" ] layers
            = None)
       [
         ("{}", [ "new.test" ]);
         ( "{ 'cloud.test' = 'allow', 'shared.test' = 'allow', \
            'NEW.TEST.' = 'deny' }",
           [ "cloud.test"; "new.test" ] );
       ]);

  check "only_a_surviving_empty_allowlist_clears_keyed_grants"
    (let deny = layer "deny" "[network_proxy.domains]\n'a.test' = 'deny'\n" in
     let grant =
       layer "grant"
         "[permissions.network.domains]\n'a.test' = 'allow'\n\
          'B.TEST.' = 'allow'\n'b.test' = 'deny'\n"
     in
     let clear =
       layer "clear"
         "[network_proxy]\nallowed_domains = []\n\
          [permissions.network]\nallowed_domains = []\n"
     in
     let entries layers =
       match composed_get [ "permissions"; "network"; "domains" ] layers with
       | Some (T.Table entries) -> List.sort compare entries
       | _ -> []
     in
     (* a surviving empty allowlist clears keyed grants, denials stay *)
     entries [ deny; grant; clear ]
     = [ ("a.test", T.String "deny"); ("b.test", T.String "deny") ]
     &&
     let replacement =
       layer "replacement"
         "[network_proxy]\nallowed_domains = ['new.test']\n\
          denied_domains = []\n"
     in
     (* a non-empty replacement resurrects the grants it supersedes *)
     entries [ deny; grant; clear; replacement ]
     = [
         ("B.TEST.", T.String "allow");
         ("a.test", T.String "allow");
         ("b.test", T.String "deny");
         ("new.test", T.String "allow");
       ]);

  check "wildcard_ports_revoke_local_exceptions_and_respect_the_surviving_deny_list"
    (let layers =
       [
         layer "deny" "[network_proxy]\ndenied_domains = ['127.0.0.1']\n";
         layer "grants"
           "[permissions.network.domains]\n'127.0.0.1' = 'allow'\n\
            'localhost' = 'allow'\n'::1' = 'allow'\n";
         layer "wildcards"
           "[network_proxy]\n\
            allowed_domains = ['127.0.0.1:*', 'localhost:*', '[::01]:*']\n";
       ]
     in
     match composed_get [ "permissions"; "network"; "domains" ] layers with
     | Some (T.Table entries) ->
         List.sort compare entries
         = [
             ("127.0.0.1", T.String "deny");
             ("127.0.0.1:*", T.String "allow");
             ("[::01]:*", T.String "allow");
             ("[::1]:*", T.String "allow");
             ("localhost:*", T.String "allow");
           ]
     | _ -> false);
  check "ipv6_grants_and_denials_preserve_published_spellings"
    (let layers =
       [
         layer "low"
           "[network_proxy.domains]\n'2001:db8::1' = 'allow'\n\
            '2001:db8::2' = 'deny'\n";
         layer "grant" "[network_proxy.domains]\n'[2001:db8::2]' = 'allow'\n";
         layer "high"
           "[permissions.network.domains]\n'2001:0db8::1' = 'allow'\n\
            '2001:0db8::2' = 'deny'\n";
       ]
     in
     match composed_get [ "permissions"; "network"; "domains" ] layers with
     | Some (T.Table entries) ->
         List.sort compare entries
         = [
             ("2001:0db8::1", T.String "allow");
             ("2001:0db8::2", T.String "deny");
             ("2001:db8::1", T.String "allow");
             ("2001:db8::2", T.String "deny");
             ("[2001:db8::2]", T.String "allow");
           ]
     | _ -> false);
  check "layered_mirrors_must_agree_on_replacements_and_the_effective_allowlist"
    (let cloud =
       layer "cloud"
         "[permissions.network]\nallowed_domains = ['a.test']\n\
          denied_domains = ['b.test']\n"
     in
     List.for_all
       (fun (legacy, nested, expected) ->
         composed_err_exact
           [
             cloud;
             layer "device"
               ("[network_proxy]\n" ^ legacy
              ^ "\n[permissions.network]\n" ^ nested ^ "\n");
           ]
           expected)
       (let same_list =
          "failed to parse requirements layer enterprise-managed \
           requirements Layer device (device): mirrored network domain \
           rules must use the same list replacements or per-host \
           updates when composed with another domain source"
        in
        [
          ("", "allowed_domains = []", same_list);
          ("", "denied_domains = []", same_list);
          ( "allowed_domains = ['c.test']",
            "domains.'c.test' = 'allow'",
            same_list );
          ( "denied_domains = ['a.test']",
            "denied_domains = ['A.TEST.']",
            "failed to parse requirements layer requirements layers: \
             enterprise-managed requirements Layer device (device), \
             enterprise-managed requirements Layer cloud (cloud): \
             mirrored network domain rules disagree after layer \
             composition" );
        ]));
  check "mixed_network_tables_reject_socket_path_rules"
    (List.for_all
       (fun device ->
         composed_err_exact
           [ layer "cloud" "[network_proxy]\n"; layer "device" device ]
           "failed to parse requirements layer requirements layers: \
            enterprise-managed requirements Layer device (device), \
            enterprise-managed requirements Layer cloud (cloud): Unix \
            socket path rules across sources require a single network \
            table spelling")
       [
         "[permissions.network.unix_sockets]\n'/tmp/managed.sock' = 'deny'\n";
         "[experimental_network]\n[permissions.network]\n\
          allow_unix_sockets = []\n";
       ]);
  check "shadowed_allows_agree_across_network_spellings"
    (let legacy =
       "[experimental_network]\nallowed_domains = ['a.test', 'b.test']\n\
        denied_domains = ['a.test', 'b.test']\n"
     in
     List.for_all
       (fun nested ->
         (* both hosts remain denied: the shadowed allows do not
            resurrect either host, in either spelling *)
         let layers = [ layer "same" (legacy ^ nested) ] in
         composed_get [ "permissions"; "network"; "domains" ] layers
         = Some
             (T.Table
                [ ("a.test", T.String "deny"); ("b.test", T.String "deny") ])
         && composed_get [ "network"; "domains" ] layers
            = composed_get [ "permissions"; "network"; "domains" ] layers
         && composed_get [ "experimental_network" ] layers = None)
       [
         "[permissions.network]\nallowed_domains = ['a.test']\n\
          denied_domains = ['a.test', 'b.test']\n";
         "[permissions.network.domains]\n'a.test' = 'deny'\n\
          'b.test' = 'deny'\n";
       ]);
  check "empty_network_allowlist_clears_inherited_allows"
    (List.for_all
       (fun table ->
         let layers =
           [
             layer "low"
               (Printf.sprintf
                  "[%s]\nallowed_domains = ['inherited.test']\n\
                   denied_domains = ['blocked.test']\n"
                  table);
             layer "high"
               (Printf.sprintf "[%s]\nallowed_domains = []\n" table);
           ]
         in
         composed_get
           [ "permissions"; "network"; "domains"; "blocked.test" ]
           layers
         = Some (T.String "deny")
         && composed_get
              [ "permissions"; "network"; "domains"; "inherited.test" ]
              layers
            = None
         && composed_get [ "permissions"; "network"; "allowed_domains" ]
              layers
            = None)
       [ "experimental_network"; "permissions.network" ]);

  check "network_surfaces_in_one_layer_must_agree"
    (List.for_all
       (fun table ->
         let dual legacy nested =
           "[" ^ table ^ "]\n" ^ legacy ^ "[permissions.network]\n" ^ nested
         in
         (* conflicting surfaces in one layer are parse errors *)
         List.for_all
           (fun (legacy, nested) ->
             match compose [ layer "conflict" (dual legacy nested) ] with
             | Error (Req.Parse_error _) -> true
             | _ -> false)
           [
             ( "allowed_domains = ['127.0.0.1:*']\n",
               "allowed_domains = ['127.0.0.1']\n" );
             ( "allowed_domains = ['one.test']\n",
               "allowed_domains = ['one.test:443/path']\n" );
             ( "review_domains = ['*.one.test']\n",
               "review_domains = ['**.ONE.TEST.']\n" );
             ( "allowed_domains = ['ONE.TEST.']\n\
                denied_domains = ['one.test']\n",
               "denied_domains = ['one.test']\n" );
           ]
         && composed_err_exact
              [
                layer "dual"
                  (dual
                     "allowed_domains = ['host.test']\n\
                      denied_domains = ['host.test']\n"
                     "allowed_domains = []\ndenied_domains = ['host.test']\n");
              ]
              "failed to parse requirements layer enterprise-managed \
               requirements Layer dual (dual): legacy and \
               permissions.network requirements specify different \
               allowed_domains replacements"
         && composed_err_exact
              [ layer "invalid" ("[" ^ table ^ "]\n[permissions.network]\nenabled = false\n") ]
              "failed to parse requirements layer enterprise-managed \
               requirements Layer invalid (invalid): legacy and \
               permissions.network requirements must describe the same \
               network policy"
         (* equivalent copies compose to the legacy spelling *)
         && composed_get
              [ "permissions"; "network"; "domains"; "MANAGED.TEST." ]
              [
                layer "same"
                  (dual
                     "allowed_domains = ['MANAGED.TEST.']\n\
                      denied_domains = ['2001:db8::1']\n\
                      review_domains = ['*.First.Test.', 'second.test', \
                      '2001:db8::2']\n"
                     "allowed_domains = ['managed.test']\n\
                      denied_domains = ['2001:0db8:0:0:0:0:0:1']\n\
                      review_domains = ['SECOND.TEST.', '?*.first.test', \
                      '*.first.test', '2001:0db8:0:0:0:0:0:2']\n");
              ]
            = Some (T.String "allow")
         (* all four legacy/nested spellings agree and publish the
            legacy domains + review list *)
         && List.for_all
              (fun legacy ->
                List.for_all
                  (fun nested ->
                    let layers =
                      [
                        layer "same"
                          (dual
                             (legacy
                             ^ "review_domains = ['*.First.Test.', \
                                'second.test', '2001:db8::2']\n")
                             (nested
                             ^ "review_domains = ['SECOND.TEST.', \
                                '?*.first.test', '*.first.test', \
                                '2001:0db8:0:0:0:0:0:2']\n"));
                      ]
                    in
                    composed_get
                      [ "permissions"; "network"; "domains"; "MANAGED.TEST." ]
                      layers
                    = Some (T.String "allow")
                    && composed_get
                         [ "permissions"; "network"; "domains"; "2001:db8::1" ]
                         layers
                       = Some (T.String "deny")
                    && composed_get
                         [ "permissions"; "network"; "review_domains" ]
                         layers
                       = Some
                           (T.Array
                              [
                                T.String "*.First.Test.";
                                T.String "second.test";
                                T.String "2001:db8::2";
                              ]))
                  [
                    "allowed_domains = ['managed.test']\n\
                     denied_domains = ['2001:0db8:0:0:0:0:0:1']\n";
                    "domains = { 'managed.test' = 'allow', \
                     '2001:0db8:0:0:0:0:0:1' = 'deny' }\n";
                  ])
              [
                "allowed_domains = ['MANAGED.TEST.']\n\
                 denied_domains = ['2001:db8::1']\n";
                "domains = { 'MANAGED.TEST.' = 'allow', \
                 '2001:db8::1' = 'deny' }\n";
              ]
         (* exact allow/deny pair stays a single denial, published
            with the legacy text *)
         && List.for_all
              (fun (left, right, published) ->
                composed_get [ "permissions"; "network"; "domains" ]
                  [ layer "same" (dual left right) ]
                = Some (T.Table [ (published, T.String "deny") ]))
              [
                ( "allowed_domains = ['ONE.TEST.']\n\
                   denied_domains = ['ONE.TEST.']\n",
                  "denied_domains = ['one.test']\n",
                  "ONE.TEST." );
                ( "denied_domains = ['one.test']\n",
                  "allowed_domains = ['ONE.TEST.']\n\
                   denied_domains = ['ONE.TEST.']\n",
                  "one.test" );
              ]
         (* empty / description-only legacy table composes to an
            empty network policy; allowed_domains = [] keeps an
            explicit empty domains map *)
         && List.for_all
              (fun fields ->
                composed_get [ "permissions"; "network" ]
                  [ layer "device" ("[" ^ table ^ "]\n" ^ fields) ]
                = Some (T.Table []))
              [ ""; "description = 'device policy'\n" ]
         && composed_get [ "permissions"; "network"; "domains" ]
              [
                layer "device"
                  ("[" ^ table ^ "]\nallowed_domains = []\n");
              ]
            = Some (T.Table []))
       [ "network_proxy"; "experimental_network" ]);
  check "remote_sandbox_config_is_applied_per_layer"
    (* hostname matching is case-insensitive and trailing-dot
       tolerant; the remote entry replaces the layer's modes *)
    (match
       Req.compose_requirements ~hostname:(Some "BUILD-01.EXAMPLE.COM.")
         [
           named_layer "req_low" "Low"
             "allowed_sandbox_modes = ['read-only']\n";
           named_layer "req_high" "High"
             "[[remote_sandbox_config]]\n\
              hostname_patterns = ['build-*.example.com']\n\
              allowed_sandbox_modes = ['workspace-write']\n";
         ]
     with
    | Ok (Some req) ->
        canon req.Req.raw
        = canon (parse "allowed_sandbox_modes = ['workspace-write']\n")
    | _ -> false);
  check "unmatched_remote_sandbox_config_does_not_shadow_lower_layers"
    (match
       Req.compose_requirements ~hostname:(Some "linux-01.example.com")
         [
           named_layer "req_low" "Low"
             "allowed_sandbox_modes = ['read-only']\n";
           named_layer "req_high" "High"
             "[[remote_sandbox_config]]\n\
              hostname_patterns = ['mac-*.example.com']\n\
              allowed_sandbox_modes = ['workspace-write']\n";
         ]
     with
    | Ok (Some req) ->
        canon req.Req.raw
        = canon (parse "allowed_sandbox_modes = ['read-only']\n")
    | _ -> false);
  check "hostname_resolver_is_not_called_without_remote_sandbox_config"
    (let calls = ref 0 in
     match
       Req.compose_requirements_with_hostname_resolver
         ~hostname_resolver:(fun () ->
           incr calls;
           Some "build-01.example.com")
         [
           named_layer "req" "No remote selector"
             "allowed_sandbox_modes = ['read-only']\n";
         ]
     with
     | Ok (Some req) ->
         !calls = 0
         && req.Req.allowed_sandbox_modes
            = Some [ Req.Req_read_only ]
         && canon req.Req.raw
            = canon (parse "allowed_sandbox_modes = ['read-only']\n")
     | _ -> false);
  check "hostname_resolver_is_called_once_for_multiple_remote_sandbox_layers"
    (let calls = ref 0 in
     match
       Req.compose_requirements_with_hostname_resolver
         ~hostname_resolver:(fun () ->
           incr calls;
           Some "build-01.example.com")
         [
           named_layer "req_low" "Low"
             "[[remote_sandbox_config]]\n\
              hostname_patterns = ['build-*.example.com']\n\
              allowed_sandbox_modes = ['read-only']\n";
           named_layer "req_high" "High"
             "[[remote_sandbox_config]]\n\
              hostname_patterns = ['build-*.example.com']\n\
              allowed_sandbox_modes = ['workspace-write']\n";
         ]
     with
     | Ok (Some req) ->
         !calls = 1
         && req.Req.allowed_sandbox_modes
            = Some [ Req.Req_workspace_write ]
         && canon req.Req.raw
            = canon (parse "allowed_sandbox_modes = ['workspace-write']\n")
     | _ -> false);
  check "rules_are_appended_in_priority_order"
    (composed_eq
       [
         layer "req_low"
           "[[rules.prefix_rules]]\npattern = [{ token = 'npm' }]\n\
            decision = 'prompt'\n";
         layer "req_high"
           "[[rules.prefix_rules]]\npattern = [{ token = 'git' }]\n\
            decision = 'forbidden'\n";
       ]
       "[[rules.prefix_rules]]\npattern = [{ token = 'git' }]\n\
        decision = 'forbidden'\n[[rules.prefix_rules]]\n\
        pattern = [{ token = 'npm' }]\ndecision = 'prompt'\n");

  check "hooks_append_groups_and_reject_conflicting_managed_dirs"
    (let group matcher command =
       Printf.sprintf
         "[[hooks.PreToolUse]]\nmatcher = '%s'\n\
          [[hooks.PreToolUse.hooks]]\ntype = 'command'\ncommand = '%s'\n"
         matcher command
     in
     let composed =
       compose
         [
           layer "req_low"
             ("[hooks]\nmanaged_dir = '/managed/hooks'\n" ^ group "Bash" "low");
           layer "req_high"
             ("[hooks]\nmanaged_dir = '/managed/hooks'\n"
             ^ group "Edit" "high");
         ]
     in
     let err_layers =
       [
         layer "req_low" "[hooks]\nmanaged_dir = '/managed/low'\n";
         layer "req_high" "[hooks]\nmanaged_dir = '/managed/high'\n";
       ]
     in
     (match composed with
      | Ok (Some req) ->
          T.get_path [ "hooks"; "managed_dir" ] req.Req.raw
          = Some (T.String "/managed/hooks")
          &&
          (match T.get_path [ "hooks"; "PreToolUse" ] req.Req.raw with
           | Some (T.Array groups) ->
               List.map
                 (fun g ->
                   ( T.get "matcher" g,
                     match T.get "hooks" g with
                     | Some (T.Array [ h ]) -> T.get "command" h
                     | _ -> None ))
                 groups
               = [
                   (Some (T.String "Edit"), Some (T.String "high"));
                   (Some (T.String "Bash"), Some (T.String "low"));
                 ]
           | _ -> false)
      | _ -> false)
     && (match compose err_layers with
         | Error e ->
             Req.composition_error_to_string e
             = "failed to compose requirements field \
                `hooks.managed_dir` between enterprise-managed \
                requirements Layer req_high (req_high) and \
                enterprise-managed requirements Layer req_low \
                (req_low): `/managed/high` conflicts \
                with `/managed/low`"
         | Ok _ -> false));
  check "active_windows_managed_dir_conflicts_fail_closed"
    (match
       Req.compose_requirements ~hostname:None
         ~hook_directory_field:Req.Windows_managed_dir
         [
           named_layer "req_low" "Low"
             "[hooks]\nwindows_managed_dir = 'C:\\managed\\low'\n";
           named_layer "req_high" "High"
             "[hooks]\nwindows_managed_dir = 'C:\\managed\\high'\n";
         ]
     with
    | Error e ->
        Req.composition_error_to_string e
        = "failed to compose requirements field \
           `hooks.windows_managed_dir` between enterprise-managed \
           requirements High (req_high) and enterprise-managed \
           requirements Low (req_low): `C:\\managed\\high` conflicts \
           with `C:\\managed\\low`"
    | Ok _ -> false);


  check "inactive_hook_dir_conflicts_do_not_fail_composition"
    (let group matcher command =
       Printf.sprintf
         "[[hooks.PreToolUse]]\nmatcher = '%s'\n\
          [[hooks.PreToolUse.hooks]]\ntype = 'command'\ncommand = '%s'\n"
         matcher command
     in
     let check_case hook_directory_field low_dirs high_dirs want_managed
         want_windows =
       let layers =
         [
           layer "req_low" (low_dirs ^ group "Bash" "low");
           layer "req_high" (high_dirs ^ group "Edit" "high");
         ]
       in
       match
         Req.compose_requirements ~hostname:None ~hook_directory_field layers
       with
       | Ok (Some req) ->
           T.get_path [ "hooks"; "managed_dir" ] req.Req.raw
           = Some (T.String want_managed)
           && T.get_path [ "hooks"; "windows_managed_dir" ] req.Req.raw
              = Some (T.String want_windows)
           &&
           (match T.get_path [ "hooks"; "PreToolUse" ] req.Req.raw with
            | Some (T.Array groups) ->
                List.map
                  (fun g ->
                    ( T.get "matcher" g,
                      match T.get "hooks" g with
                      | Some (T.Array [ h ]) -> T.get "command" h
                      | _ -> None ))
                  groups
                = [
                    (Some (T.String "Edit"), Some (T.String "high"));
                    (Some (T.String "Bash"), Some (T.String "low"));
                  ]
            | _ -> false)
       | _ -> false
     in
     check_case Req.Managed_dir
       "[hooks]\nmanaged_dir = '/managed/hooks'\n\
        windows_managed_dir = 'C:\\managed\\low'\n"
       "[hooks]\nmanaged_dir = '/managed/hooks'\n\
        windows_managed_dir = 'C:\\managed\\high'\n"
       "/managed/hooks" "C:\\managed\\high"
     && check_case Req.Windows_managed_dir
          "[hooks]\nmanaged_dir = '/managed/low'\n\
           windows_managed_dir = 'C:\\managed\\hooks'\n"
          "[hooks]\nmanaged_dir = '/managed/high'\n\
           windows_managed_dir = 'C:\\managed\\hooks'\n"
          "/managed/high" "C:\\managed\\hooks");

  check "permissions_deny_read_unions_while_profiles_use_regular_toml_merge"
    (let layers =
       [
         layer "low"
           "[permissions.filesystem]\ndeny_read = ['/secret', \
            '/other-secret']\n[permissions.managed-standard]\n\
            description = 'Low profile'\nextends = ':workspace'\n";
         layer "high"
           "[permissions.filesystem]\ndeny_read = ['/secret']\n\
            [permissions.managed-standard]\n\
            description = 'High profile'\n";
       ]
     in
     composed_get [ "permissions"; "filesystem"; "deny_read" ] layers
     = Some (T.Array [ T.String "/secret"; T.String "/other-secret" ])
     && composed_get [ "permissions"; "managed-standard"; "description" ]
          layers
        = Some (T.String "High profile")
     && composed_get [ "permissions"; "managed-standard"; "extends" ] layers
        = Some (T.String ":workspace"));
  check "managed_file_rules_preserve_denials_and_normalize_destinations"
    (let low =
       "[permissions.credentials]\nfuture_setting = true\n\
        files = [{ path = '/token', url_prefixes = \
        ['https://a.example/', 'https://b.example/'] }]\n\
        [permissions.build]\nextends = ':read-only'\n\
        credentials.mask_files = true\ncredentials.future_setting = true\n\
        [permissions.team]\nextends = ':read-only'\n\
        credentials.mask_files = false\n\
        [permissions.conflict.credentials]\nmask_files = true\n\
        files = [{ path = '/token', url_prefixes = \
        ['https://a.example/private'] }]\n"
     in
     let high =
       "[permissions.credentials]\nfiles = [{ path = '/token', \
        url_prefixes = ['https://b.example/', 'https://a.example/', \
        'https://a.example/'] }]\n\
        [permissions.team.credentials]\nmask_files = true\n\
        [permissions.conflict.credentials]\nfiles = [{ path = '/token', \
        url_prefixes = ['https://a.example/', 'https://b.example/'] }]\n"
     in
     let user =
       parse
         "[build.credentials]\nmask_files = false\n\
          files = [{ path = '/other', url_prefixes = \
          ['https://other.example/'] }]\n\
          [child]\nextends = 'team'\ncredentials.mask_files = true\n"
     in
     match compose [ layer "low" low; layer "high" high ] with
     | Ok (Some req) -> (
         let managed =
           Option.value (T.get "permissions" req.Req.raw)
             ~default:(T.Table [])
         in
         let rules_for profile_id =
           Req.credential_files_for_profile ~managed ~profiles:user
             ~user:(Some user) profile_id
         in
         rules_for None = Ok []
         && rules_for (Some "child") = Ok []
         &&
         (match rules_for (Some "conflict") with
         | Ok rules -> List.length rules = 2
         | Error _ -> false)
         && rules_for (Some "build")
            = Ok
                [
                  {
                    Req.path = "/token";
                    extract = None;
                    url_prefixes =
                      [ "https://a.example/"; "https://b.example/" ];
                  };
                ])
     | _ -> false);
  
  check "permissions_network_merges_with_higher_precedence_filesystem_requirements"
    (match
       compose
         [
           layer "req_low"
             "[permissions.network]\nenabled = true\n\
              [permissions.managed]\nextends = ':workspace'\n";
           layer "req_high"
             "[permissions.filesystem]\ndeny_read = ['/secret']\n\
              [permissions.network.domains]\n'example.com' = 'allow'\n";
           layer "profile"
             "[permissions.other]\nextends = ':workspace'\n\
              [permissions.other.network]\nenabled = false\n";
         ]
     with
     | Ok (Some req) ->
         T.get_path [ "network"; "enabled" ] req.Req.raw
         = Some (T.Boolean true)
         && T.get_path [ "permissions"; "filesystem"; "deny_read" ] req.Req.raw
            = Some (T.Array [ T.String "/secret" ])
         && T.get_path
              [ "permissions"; "network"; "domains"; "example.com" ]
              req.Req.raw
            = Some (T.String "allow")
         && T.get_path [ "permissions"; "managed"; "extends" ] req.Req.raw
            = Some (T.String ":workspace")
         && T.get_path [ "permissions"; "other"; "extends" ] req.Req.raw
            = Some (T.String ":workspace")
         && T.get_path [ "permissions"; "other"; "network"; "enabled" ]
              req.Req.raw
            = Some (T.Boolean false)
     | _ -> false);
  check "deny_read_only_layers_do_not_leave_empty_permissions_tables"
    (match
       compose
         [
           named_layer "req_high" "High"
             "[permissions.filesystem]\ndeny_read = ['/secret']\n";
         ]
     with
     | Ok (Some req) ->
         T.get_path [ "permissions"; "filesystem"; "deny_read" ] req.Req.raw
         = Some (T.Array [ T.String "/secret" ])
         && T.get_path [ "permissions"; "filesystem" ] req.Req.raw
            = Some
                (T.Table
                   [ ("deny_read", T.Array [ T.String "/secret" ]) ])
         && T.get_path [ "permissions" ] req.Req.raw
            = Some
                (T.Table
                   [
                     ( "filesystem",
                       T.Table
                         [ ("deny_read", T.Array [ T.String "/secret" ]) ] );
                   ])
     | _ -> false)

(* ---------- requirements_layers/stack_tests ---------- *)

let () =
  check "empty_layers_compose_to_none"
    (compose [] = Ok None
    && compose [ layer "empty" "" ] = Ok None
    && compose [ layer "a" ""; mdm_layer ""; system_layer "" ] = Ok None);

  check "higher_priority_workspace_announcements_replace_the_list_in_file_order"
    (let repeat s n =
       let buf = Buffer.create (String.length s * n) in
       for _ = 1 to n do
         Buffer.add_string buf s
       done;
       Buffer.contents buf
     in
     let message = repeat "é" 500 in
     let title = repeat "界" 100 in
     let button_label = repeat "✓" 100 in
     let low =
       "workspace_announcements = [{ id = 'old', message = 'Old notice' }]\n"
     in
     let high =
       Printf.sprintf
         "[[workspace_announcements]]\nid = 'z'\nmessage = '%s'\n\
          title = '%s'\n[[workspace_announcements]]\nid = 'a'\n\
          message = 'Another notice'\nbutton_label = '%s'\n"
         message title button_label
     in
     composed_get [ "workspace_announcements" ]
       [ layer "low" low; layer "high" high ]
     = Some
         (T.Array
            [
              T.Table
                [
                  ("id", T.String "z");
                  ("message", T.String message);
                  ("title", T.String title);
                ];
              T.Table
                [
                  ("id", T.String "a");
                  ("message", T.String "Another notice");
                  ("button_label", T.String button_label);
                ];
            ])
     && composed_get [ "workspace_announcements" ]
          [ layer "low" low; layer "high" "workspace_announcements = []\n" ]
        = Some (T.Array []));
  
  check "allow_local_defaults_to_true_after_composition"
    (List.for_all
       (fun (contents, configured, allowed) ->
         empty contents = (configured = None)
         &&
         match
           compose
             [
               named_layer "baseline" "Baseline" contents;
               named_layer "other" "Other settings"
                 "allow_remote_control = false\n";
             ]
         with
         | Ok (Some req) ->
             T.get "allow_local" req.Req.raw
             = Option.map (fun b -> T.Boolean b) configured
             && Req.local_allowed req = allowed
             && req.Req.allow_local = configured
             && (match configured with
                | None -> true
                | Some _ ->
                    Req.field_source req "allow_local"
                    = Req.Enterprise_managed
                        { id = "baseline"; name = "Baseline" })
         | _ -> false)
       [ ("", None, true); ("allow_local = true\n", Some true, true);
         ("allow_local = false\n", Some false, false) ]);
  check "allow_local_rejects_non_boolean_requirements"
    (Typed.validate_requirements_toml (parse "allow_local = 'yes'\n")
     = Error
         "invalid type: string \"yes\", expected a boolean for \
          `allow_local`"
    && Typed.validate_requirements_toml (parse "allow_local = 1\n")
       = Error
           "invalid type: integer `1`, expected a boolean for \
            `allow_local`"
    && composed_err_exact
         [ named_layer "invalid" "Invalid" "allow_local = \"false\"\n" ]
         "failed to parse requirements layer enterprise-managed \
          requirements Invalid (invalid): invalid type: string \
          \"false\", expected a boolean for `allow_local`"
    (* strip_cloud_auth_requirements runs before the per-layer
       deserialize: ill-typed local-only auth fields in an
       enterprise layer are ignored, not parse errors *)
    && composed_get [ "allow_login_shell" ]
         [
           named_layer "cloud" "Cloud"
             "allowed_login_methods = [1]\n\
              cli_auth_credentials_store = 'bogus'\n\
              chatgpt_base_url = 7\nallow_login_shell = false\n";
         ]
       = Some (T.Boolean false)
    && composed_get [ "allowed_login_methods" ]
         [
           named_layer "cloud" "Cloud"
             "allowed_login_methods = [1]\nallow_login_shell = false\n";
         ]
       = None);

  check "cloud_auth_requirements_do_not_override_local_or_discard_other_policy"
    (let local =
       {
         Req.source = Req.Unknown;
         contents =
           "allowed_login_methods = ['api']\n\
            cli_auth_credentials_store = 'keyring'\n\
            chatgpt_base_url = 'https://managed.example/backend-api/'\n";
         base_dir = None;
       }
     in
     List.for_all
       (fun cloud_auth ->
         match
           compose
             [
               local;
               layer "req_cloud"
                 (cloud_auth ^ "allow_login_shell = false\n");
             ]
         with
         | Ok (Some req) ->
             let into = Req.requirements_into_toml req in
             T.get "allowed_login_methods" into
             = Some (T.Array [ T.String "api" ])
             && T.get "cli_auth_credentials_store" into
                = Some (T.String "keyring")
             && T.get "chatgpt_base_url" into
                = Some (T.String "https://managed.example/backend-api/")
             && T.get "allow_login_shell" into = Some (T.Boolean false)
             && T.get "allowed_chatgpt_workspaces" into = None
         | _ -> false)
       [
         "allowed_login_methods = ['api', 'chatgpt']\n\
          allowed_chatgpt_workspaces = ['other']\n";
         "allowed_login_methods = ['saml']\n\
          allowed_chatgpt_workspaces = 'invalid'\n\
          cli_auth_credentials_store = 'invalid'\n\
          chatgpt_base_url = false\n";
       ]);


  check "top_level_values_use_toml_priority"
    (let low =
       "allowed_approval_policies = ['on-request']\n\
        allowed_sandbox_modes = ['workspace-write']\n\
        default_permissions = ':workspace'\nallow_local = true\n\
        allow_remote_control = true\n\
        unsafe_enforce_sqlite_journal_mode = false\n\
        additional_developer_instructions = 'Lower-priority instructions.'\n\
        [allowed_permission_profiles]\n':read-only' = true\n\
        ':workspace' = true\n"
     in
     let high =
       "allowed_approval_policies = ['never']\n\
        allowed_sandbox_modes = ['read-only']\n\
        default_permissions = ':read-only'\nallow_local = false\n\
        allow_remote_control = false\n\
        unsafe_enforce_sqlite_journal_mode = true\n\
        additional_developer_instructions = ''\n\
        [allowed_permission_profiles]\n':danger-full-access' = false\n\
        ':workspace' = false\n"
     in
     let expected =
       "allowed_approval_policies = ['never']\n\
        allowed_sandbox_modes = ['read-only']\n\
        default_permissions = ':read-only'\nallow_local = false\n\
        allow_remote_control = false\n\
        unsafe_enforce_sqlite_journal_mode = true\n\
        additional_developer_instructions = ''\n\
        [allowed_permission_profiles]\n':danger-full-access' = false\n\
        ':read-only' = true\n':workspace' = false\n"
     in
     match compose [ layer "low" low; layer "high" high ] with
     | Ok (Some req) ->
         let rec sort_value = function
           | T.Table entries ->
               T.Table
                 (List.sort compare
                    (List.map (fun (k, v) -> (k, sort_value v)) entries))
           | T.Array items -> T.Array (List.map sort_value items)
           | other -> other
         in
         sort_value (Req.requirements_into_toml req)
         = sort_value (parse expected)
     | _ -> false);

  check "new_thread_model_defaults_use_toml_priority"
    (composed_eq
       [
         layer "low"
           "[models.new_thread]\nmodel = 'low-priority-model'\n\
            model_reasoning_effort = 'low'\nservice_tier = 'flex'\n";
         layer "high"
           "[models.new_thread]\nmodel = 'high-priority-model'\n\
            model_reasoning_effort = 'high'\nservice_tier = 'fast'\n";
       ]
       "[models.new_thread]\nmodel = 'high-priority-model'\n\
        model_reasoning_effort = 'high'\nservice_tier = 'fast'\n");

  check "auto_review_required_models_are_unioned_without_overwriting_new_thread_defaults"
    (let layers =
       [
         layer "req_low"
           "[auto_review]\nrequired_on_models = ['low-model', \
            'shared-model']\n[models.new_thread]\n\
            model = 'low-priority-model'\nmodel_reasoning_effort = 'low'\n";
         layer "req_high"
           "[auto_review]\nrequired_on_models = ['high-model', \
            'shared-model']\n[models.new_thread]\n\
            model = 'high-priority-model'\n";
         layer "req_empty" "[auto_review]\nrequired_on_models = []\n";
       ]
     in
     match compose layers with
     | Ok (Some req) ->
         T.get_path [ "auto_review"; "required_on_models" ] req.Req.raw
         = Some
             (T.Array
                [
                  T.String "high-model";
                  T.String "shared-model";
                  T.String "low-model";
                ])
         && T.get_path [ "models"; "new_thread"; "model" ] req.Req.raw
            = Some (T.String "high-priority-model")
         && T.get_path
              [ "models"; "new_thread"; "model_reasoning_effort" ] req.Req.raw
            = Some (T.String "low")
         && Req.field_source req "auto_review"
            = Req.Composite
                [
                  Req.Enterprise_managed
                    { id = "req_high"; name = "Layer req_high" };
                  Req.Enterprise_managed
                    { id = "req_low"; name = "Layer req_low" };
                ]
     | _ -> false);
  
  check "relative_paths_resolve_against_their_own_layer_base"
    ((match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source =
               Req.Enterprise_managed { id = "req_low"; name = "Low" };
             contents = "sqlite_home = 'state'\nlog_dir = 'low-logs'\n";
             base_dir = Some "/low";
           };
           {
             Req.source =
               Req.Enterprise_managed { id = "req_high"; name = "High" };
             contents = "log_dir = 'high-logs'\nmodel_catalog_json = 'models.json'\n";
             base_dir = Some "/high";
           };
         ]
     with
     | Ok (Some req) ->
         T.get "sqlite_home" req.Req.raw = Some (T.String "/low/state")
         && T.get "log_dir" req.Req.raw = Some (T.String "/high/high-logs")
         && T.get "model_catalog_json" req.Req.raw
            = Some (T.String "/high/models.json")
     | _ -> false)
     (* round 23: AbsolutePathBuf fields deserialize through
        path_context::resolve -- relative spellings without a
        layer base fail the layer exactly, home-relative
        spellings resolve against $HOME, and glob characters in
        a literal path are not pattern syntax here *)
     && List.for_all
          (fun (contents, message) ->
            composed_err_exact [ based_layer None contents ]
              ("failed to parse requirements layer <unspecified>: "
              ^ message))
          [
            ( "sqlite_home = 'state'\n",
              "path `state` is not absolute using POSIX path syntax" );
            ( "log_dir = 'logs'\n",
              "path `logs` is not absolute using POSIX path syntax" );
            ( "model_catalog_json = 'models.json'\n",
              "path `models.json` is not absolute using POSIX path syntax"
            );
            ( "sqlite_home = ''\n",
              "path `` is not absolute using POSIX path syntax" );
            ( "log_dir = './logs'\n",
              "path `./logs` is not absolute using POSIX path syntax" );
          ]
     && List.for_all
          (fun (key, contents, expected) ->
            composed_get [ key ] [ based_layer (Some "/base") contents ]
            = Some (T.String expected))
          [
            ("sqlite_home", "sqlite_home = 'state'\n", "/base/state");
            ("log_dir", "log_dir = '../logs'\n", "/logs");
            ( "model_catalog_json",
              "model_catalog_json = '/abs/models.json'\n",
              "/abs/models.json" );
            ("sqlite_home", "sqlite_home = '/a/sam[1]'\n", "/a/sam[1]");
            ("log_dir", "log_dir = '/a/b]c'\n", "/a/b]c");
            ("sqlite_home", "sqlite_home = '/a//b/'\n", "/a/b");
          ]
     && (let old_home = Sys.getenv_opt "HOME" in
         Unix.putenv "HOME" "/home/alice";
         let resolved =
           composed_get [ "sqlite_home" ]
             [ based_layer None "sqlite_home = '~/state'\n" ]
           = Some (T.String "/home/alice/state")
           && composed_get [ "log_dir" ]
                [ based_layer None "log_dir = '~'\n" ]
              = Some (T.String "/home/alice")
         in
         (match old_home with
          | Some home -> Unix.putenv "HOME" home
          | None -> Unix.putenv "HOME" "");
         resolved));
  check "otel_requirements_compose_exact_values_atomic_exporters_and_metadata"
    (let with_base base (entry : Req.requirements_layer_entry) =
       { entry with base_dir = Some base }
     in
     let layers =
       [
         with_base "/layers/low"
           (layer "low"
              "[otel]\ntool_result = { max_bytes = 1024 }\n\
               log_user_prompt = true\nenvironment = 'low'\n\
               exporter = { otlp-http = { endpoint = 'https://low.example', \
               protocol = 'json', headers = { stale = 'low' }, \
               tls = { ca-certificate = 'low-ca.pem' } } }\n\
               trace_exporter = { otlp-grpc = { \
               endpoint = 'https://low.example', \
               tls = { client-certificate = 'low-client.pem' } } }\n\
               metrics_exporter = 'statsig'\n\
               span_attributes = { shared = 'low', lower = 'preserved' }\n\
               resource_attributes = { shared = 'low', lower = 'preserved' }\n\
               tracestate = { shared = { tenant = 'low', region = 'us' }, \
               lower = { tenant = 'preserved' }, empty = {} }\n");
         with_base "/layers/high"
           (layer "high"
              "[otel]\ntool_result = { max_bytes = 4096 }\n\
               log_user_prompt = false\nenvironment = 'high'\n\
               exporter = { otlp-http = { endpoint = 'https://high.example', \
               protocol = 'binary', tls = { ca-certificate = 'high-ca.pem' } } }\n\
               metrics_exporter = 'none'\n\
               span_attributes = { shared = 'high', higher = 'added' }\n\
               resource_attributes = { shared = 'high', higher = 'added' }\n\
               tracestate = { shared = { tenant = 'replacement' }, \
               lower = {}, higher = { tenant = 'added' } }\n");
         layer "empty"
           "[otel]\nspan_attributes = {}\nresource_attributes = {}\n\
            tracestate = { lower = {} }\n";
       ]
     in
     composed_get [ "otel"; "environment" ] layers
     = Some (T.String "high")
     && composed_get [ "otel"; "log_user_prompt" ] layers
        = Some (T.Boolean false)
     && composed_get [ "otel"; "tool_result"; "max_bytes" ] layers
        = Some (T.Integer 4096L)
     && composed_get [ "otel"; "metrics_exporter" ] layers
        = Some (T.String "none")
     && composed_get
          [ "otel"; "exporter"; "otlp-http"; "endpoint" ]
          layers
        = Some (T.String "https://high.example")
     && composed_get [ "otel"; "exporter"; "otlp-http"; "headers" ] layers
        = None
     && composed_get
          [ "otel"; "exporter"; "otlp-http"; "tls"; "ca-certificate" ]
          layers
        = Some (T.String "/layers/high/high-ca.pem")
     && composed_get
          [
            "otel"; "trace_exporter"; "otlp-grpc"; "tls";
            "client-certificate";
          ]
          layers
        = Some (T.String "/layers/low/low-client.pem")
     && composed_get [ "otel"; "span_attributes"; "lower" ] layers
        = Some (T.String "preserved")
     && composed_get [ "otel"; "span_attributes"; "shared" ] layers
        = Some (T.String "high")
     && composed_get [ "otel"; "resource_attributes"; "higher" ] layers
        = Some (T.String "added")
     && composed_get [ "otel"; "tracestate"; "shared"; "tenant" ] layers
        = Some (T.String "replacement")
     && composed_get [ "otel"; "tracestate"; "shared"; "region" ] layers
        = Some (T.String "us")
     && composed_get [ "otel"; "tracestate"; "lower"; "tenant" ] layers
        = Some (T.String "preserved")
     && composed_get [ "otel"; "tracestate"; "empty" ] layers = None
     && composed_get
          [ "otel"; "exporter" ]
          [
            layer "mixed"
              "[otel]\nexporter = 'none'\nspan_attributes = {}\n\
               tracestate = { empty = {} }\n";
          ]
        = Some (T.String "none")
     && List.for_all
          (fun empty -> compose [ layer "empty" empty ] = Ok None)
          [
            "[otel]\n";
            "[otel.span_attributes]\n";
            "[otel.resource_attributes]\n";
            "[otel.tracestate.empty]\n";
          ]);

  check "otel_managed_headers_follow_each_exporters_owning_layer"
    (let otel_of src =
       match T.get "otel" (parse src) with
       | Some otel -> otel
       | None -> T.Table []
     in
     let system =
       otel_of
         "[otel]\nheaders_helper = '/opt/company/headers'\n\
          exporter = { otlp-http = { endpoint = \
          'https://collector.example/logs', protocol = 'binary' } }\n\
          trace_exporter = { otlp-http = { endpoint = \
          'https://collector.example/traces', protocol = 'binary' } }\n\
          metrics_exporter = { otlp-http = { endpoint = \
          'https://collector.example/metrics', protocol = 'binary' } }\n"
     in
     let cloud =
       otel_of
         "[otel]\ntrace_exporter = { otlp-http = { endpoint = \
          'https://other.example/traces', protocol = 'binary' } }\n"
     in
     let mdm =
       otel_of
         "[otel]\nheaders_helper = '/opt/company/mdm-headers'\n\
          metrics_exporter = { otlp-http = { endpoint = \
          'https://mdm.example/metrics', protocol = 'binary' } }\n\
          exporter = { otlp-http = { endpoint = '', protocol = 'binary' } }\n"
     in
     List.for_all
       (fun (layers, command, logs, traces, metrics) ->
         match Otel.otel_compose_layers layers with
         | Some merged ->
             merged.Otel.merged_layer.Otel.headers_helper = Some command
             && Otel.otel_headers_helper_targets merged.Otel.merged_layer
                  merged.Otel.merged_managed_targets
                = { Otel.logs; traces; metrics }
         | None -> false)
       [
         ([ system ], "/opt/company/headers", true, true, true);
         ([ system; cloud ], "/opt/company/headers", true, false, true);
         ( [ system; cloud; mdm ],
           "/opt/company/mdm-headers",
           false,
           false,
           true );
       ]);

  check "cloud_requirements_cannot_configure_daemon_updates"
    (List.for_all
       (fun table ->
         composed_err_exact
           [ layer "cloud" ("[" ^ table ^ "]\ndaemon_updates = false\n") ]
           "failed to parse requirements layer enterprise-managed \
            requirements Layer cloud (cloud): \
            features.daemon_updates may only be configured in local \
            managed requirements")
       [ "features"; "feature_requirements" ]);
  check "otel_cloud_requirements_cannot_install_or_reschedule_a_helper"
    (List.for_all
       (fun setting ->
         composed_err_exact
           [ layer "cloud" ("[otel]\n" ^ setting ^ "\n") ]
           "failed to parse requirements layer enterprise-managed \
            requirements Layer cloud (cloud): OTel headers helpers may \
            only be configured in local managed requirements")
       [
         "headers_helper = 'headers'";
         "headers_helper_refresh_interval_ms = 1";
       ]);
  check "provider_auth_missing_command_is_rejected_after_composition"
    ((match
        compose
          [
            layer "low" "[model_providers.gateway]\nname = 'Gateway'\n";
            layer "high" "[model_providers.gateway.auth]\ntimeout_ms = 10000\n";
          ]
      with
      | Error (Req.Composed_parse_error { message }) ->
          message = "missing field `command`"
      | _ -> false)
     (* round 21: ModelProviderInfo full typing on the merged table
        (per-layer fragments stay exempt); schemars-only deny means
        unknown provider/auth/aws/capabilities keys stay ignored *)
     && List.for_all
          (fun (src, message) -> invalid_exact src message)
          [
            ( "[model_providers]\ncompany = 7\n",
              "invalid type: integer `7`, expected a table for \
               `model_providers.company`" );
            ( "[model_providers.company]\nname = 7\n",
              "invalid type: integer `7`, expected a string for \
               `model_providers.company.name`" );
            ( "[model_providers.company]\nbase_url = true\n",
              "invalid type: boolean `true`, expected a string for \
               `model_providers.company.base_url`" );
            ( "[model_providers.company]\nrequires_openai_auth = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `model_providers.company.requires_openai_auth`" );
            ( "[model_providers.company]\nrequest_max_retries = -1\n",
              "invalid type for \
               `model_providers.company.request_max_retries`, expected a \
               nonnegative integer" );
            ( "[model_providers.company]\nstream_idle_timeout_ms = 1.5\n",
              "invalid type for \
               `model_providers.company.stream_idle_timeout_ms`, expected a \
               nonnegative integer" );
            ( "[model_providers.company]\nwire_api = 'grpc'\n",
              "unknown variant `grpc` for \
               `model_providers.company.wire_api`, expected `responses`" );
            ( "[model_providers.company]\nwire_api = 'chat'\n",
              "`wire_api = \"chat\"` is no longer supported.\nHow to fix: set \
               `wire_api = \"responses\"` in your provider config.\nMore info: \
               https://github.com/openai/codex/discussions/7782" );
            ( "[model_providers.company.http_headers]\n'x-a' = 7\n",
              "invalid type for \
               `model_providers.company.http_headers.x-a`, expected a string" );
            ( "[model_providers.company]\nquery_params = 'a=b'\n",
              "invalid type: string \"a=b\", expected a table for \
               `model_providers.company.query_params`" );
            ( "[model_providers.company.auth]\ncommand = 7\n",
              "invalid type: integer `7`, expected a string for \
               `model_providers.company.auth.command`" );
            ( "[model_providers.company.auth]\ncommand = 'get'\nargs = 'x'\n",
              "invalid type: string \"x\", expected a list of strings for \
               `model_providers.company.auth.args`" );
            ( "[model_providers.company.auth]\ncommand = 'get'\n\
               timeout_ms = 0\n",
              "invalid type for `model_providers.company.auth.timeout_ms`, \
               expected a nonzero integer" );
            ( "[model_providers.company.auth]\ncommand = 'get'\n\
               refresh_interval_ms = -1\n",
              "invalid type for \
               `model_providers.company.auth.refresh_interval_ms`, expected a \
               nonnegative integer" );
            ( "[model_providers.company.auth]\ncommand = 'get'\ncwd = 7\n",
              "invalid type: integer `7`, expected a string for \
               `model_providers.company.auth.cwd`" );
            ( "[model_providers.company.aws]\nprofile = 7\n",
              "invalid type: integer `7`, expected a string for \
               `model_providers.company.aws.profile`" );
            ( "[model_providers.company.aws.credential_export]\nargs = []\n",
              "missing field `command`" );
            ( "[model_providers.company.aws.auth_refresh]\ncommand = 'aws'\n\
               timeout_ms = 0\n",
              "invalid type for \
               `model_providers.company.aws.auth_refresh.timeout_ms`, \
               expected a nonzero integer" );
            ( "[model_providers.company.capabilities]\n\
               cyber_access_programs = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `model_providers.company.capabilities.cyber_access_programs`" );
            ( "[model_providers.company.capabilities]\n\
               remote_compaction = 'v3'\n",
              "unknown variant `v3` for \
               `model_providers.company.capabilities.remote_compaction`, \
               expected `unsupported`, `v2`" );
            ( "[model_providers.company.gateway_oauth]\n\
               authorization_url = 'https://a.example/'\n\
               token_url = 'https://a.example/token'\n",
              "missing field `client_id` in \
               model_providers.company.gateway_oauth" );
            ( "[model_providers.company.gateway_oauth]\n\
               authorization_url = 'https://a.example/'\n\
               token_url = 'https://a.example/token'\nclient_id = 'c'\n\
               redirect_port = 70000\n",
              "invalid value: integer `70000`, expected u16 for \
               `model_providers.company.gateway_oauth.redirect_port`" );
            ( "[model_providers.company.gateway_oauth]\n\
               authorization_url = 'https://a.example/'\n\
               token_url = 'https://a.example/token'\nclient_id = 'c'\n\
               credentials_store = 'vault'\n",
              "unknown variant `vault` for \
               `model_providers.company.gateway_oauth.credentials_store`, \
               expected `keyring`, `file`" );
            ( "[model_providers.company.gateway_oauth]\n\
               authorization_url = 'https://a.example/'\n\
               token_url = 'https://a.example/token'\nclient_id = 'c'\n\
               bogus = 1\n",
              "unknown field `bogus` in \
               model_providers.company.gateway_oauth" );
            ( "[model_providers.company.gateway_oauth.credential_export]\n\
               command = 'get'\ntimeout_ms = 0\n",
              "invalid type for \
               `model_providers.company.gateway_oauth.credential_export.\
               timeout_ms`, expected a nonzero integer" );
            ( "[model_providers.company.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               delivery = {kind = 'cookie', name = 's', scheme = 'Bearer'}\n",
              "unknown field `scheme` in \
               model_providers.company.gateway_oauth.delivery" );
            ( "[model_providers.company.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               delivery = {kind = 'query', name = 's'}\n",
              "unknown variant `query` for \
               `model_providers.company.gateway_oauth.delivery.kind`, \
               expected one of `header`, `cookie`" );
            ( "[model_providers.company.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               openai_delivery = {kind = 'cookie', name = 's'}\n",
              "unknown variant `cookie` for \
               `model_providers.company.gateway_oauth.openai_delivery.kind`, \
               expected `header`" );
          ]
     && List.for_all valid
          [
            "[model_providers.company]\nname = 'Company'\n\
             base_url = 'https://a.example/v1'\nwire_api = 'responses'\n\
             request_max_retries = 0\nrequires_openai_auth = false\n\
             future_field = 1\ninclude_internal_metadata = true\n\
             [model_providers.company.http_headers]\n'x-a' = 'b'\n\
             [model_providers.company.auth]\ncommand = 'get'\n\
             args = ['--json']\ntimeout_ms = 5000\n\
             refresh_interval_ms = 0\nfuture_auth = 1\n\
             [model_providers.company.capabilities]\n\
             external_web_access = true\nremote_compaction = 'v2'\n\
             tool_search_fallback = true\n";
            "[model_providers.company.gateway_oauth]\n\
             authorization_url = 'https://a.example/'\n\
             token_url = 'https://a.example/token'\nclient_id = 'c'\n\
             scopes = ['openid']\nredirect_port = 0\n\
             credentials_store = 'file'\n\
             delivery = {kind = 'header', name = 'x-gateway'}\n\
             openai_delivery = {kind = 'header', name = 'x-openai'}\n";
            "[model_providers.company.gateway_oauth]\n\
             credential_export = {command = 'get', timeout_ms = 1000}\n\
             delivery = {kind = 'cookie', name = 'session'}\n";
          ]);

  check "composition_strategy_applies_to_non_cloud_layers"
    (let system =
       {
         Req.source =
           Req.System_requirements_toml
             { file = "/etc/codex/requirements.toml" };
         contents =
           "allowed_approval_policies = ['on-request']\n\
            allow_remote_control = true\n[features]\nshared = false\n\
            system = true\n[[rules.prefix_rules]]\n\
            pattern = [{ token = 'npm' }]\ndecision = 'prompt'\n\
            [permissions.filesystem]\ndeny_read = ['/other-secret']\n";
         base_dir = None;
       }
     in
     let mdm =
       {
         Req.source =
           Req.Mdm_managed_preferences
             { domain = "com.openai.codex"; key = "requirements_toml_base64" };
         contents =
           "allowed_approval_policies = ['never']\n\
            allow_remote_control = false\n[features]\nshared = true\n\
            [[rules.prefix_rules]]\npattern = [{ token = 'git' }]\n\
            decision = 'forbidden'\n[permissions.filesystem]\n\
            deny_read = ['/secret']\n";
         base_dir = None;
       }
     in
     match compose [ system; mdm ] with
     | Ok (Some req) ->
         let into = Req.requirements_into_toml req in
         T.get "allowed_approval_policies" into
         = Some (T.Array [ T.String "never" ])
         && T.get "allow_remote_control" into = Some (T.Boolean false)
         && T.get_path [ "features"; "shared" ] into
            = Some (T.Boolean true)
         && T.get_path [ "features"; "system" ] into
            = Some (T.Boolean true)
         && (match T.get_path [ "rules"; "prefix_rules" ] into with
            | Some (T.Array [ first; second ]) ->
                T.get "decision" first = Some (T.String "forbidden")
                && T.get "decision" second = Some (T.String "prompt")
            | _ -> false)
         && T.get_path [ "permissions"; "filesystem"; "deny_read" ] into
            = Some (T.Array [ T.String "/secret"; T.String "/other-secret" ])
         && Req.field_source req "allowed_approval_policies"
            = Req.Mdm_managed_preferences
                {
                  domain = "com.openai.codex";
                  key = "requirements_toml_base64";
                }
         && Req.field_source req "allow_remote_control"
            = Req.Mdm_managed_preferences
                {
                  domain = "com.openai.codex";
                  key = "requirements_toml_base64";
                }
     | _ -> false);
  check "single_regular_layer_keeps_enterprise_managed_source"
    (match
       compose
         [
           named_layer "req_1" "Security baseline"
             "allow_managed_hooks_only = true\n";
         ]
     with
     | Ok (Some req) ->
         req.Req.source
         = Req.Enterprise_managed
             { id = "req_1"; name = "Security baseline" }
         && Req.field_source req "allow_managed_hooks_only"
            = Req.Enterprise_managed
                { id = "req_1"; name = "Security baseline" }
         && T.get "allow_managed_hooks_only" req.Req.raw
            = Some (T.Boolean true)
     | _ -> false);

  check "regular_toml_merge_recurses_into_tables"
    (let low =
       "[features]\nbeta = false\nshared = false\n\
        [apps.connector_1]\nenabled = false\n\
        [apps.connector_1.tools.search]\napproval_mode = 'prompt'\n\
        [apps.connector_1.tools.list]\napproval_mode = 'prompt'\n"
     in
     let high =
       "[features]\nalpha = true\nshared = true\n\
        [apps.connector_1]\nenabled = true\n\
        [apps.connector_1.tools.search]\napproval_mode = 'approve'\n"
     in
     let layers = [ layer "low" low; layer "high" high ] in
     composed_get [ "features"; "alpha" ] layers = Some (T.Boolean true)
     && composed_get [ "features"; "beta" ] layers = Some (T.Boolean false)
     && composed_get [ "features"; "shared" ] layers = Some (T.Boolean true)
     && composed_get [ "apps"; "connector_1"; "enabled" ] layers
        = Some (T.Boolean true)
     && composed_get
          [ "apps"; "connector_1"; "tools"; "list"; "approval_mode" ] layers
        = Some (T.String "prompt")
     && composed_get
          [ "apps"; "connector_1"; "tools"; "search"; "approval_mode" ] layers
        = Some (T.String "approve"));
  check "feature_aliases_merge_with_layer_precedence"
    (List.for_all
       (fun (low_key, high_key) ->
         composed_eq
           [
             named_layer "req_low" "Low"
               (Printf.sprintf
                  "[%s]\nchronicle = true\nshell_snapshot = false\n"
                  low_key);
             named_layer "req_high" "High"
               (Printf.sprintf "[%s]\nchronicle = false\napps = false\n"
                  high_key);
           ]
           "[features]\nchronicle = false\nshell_snapshot = false\n\
            apps = false\n")
       [
         ("features", "feature_requirements");
         ("feature_requirements", "features");
       ]);
  check "merged_table_source_is_composite_in_priority_order"
    (let high_source =
       Req.Enterprise_managed { id = "req_high"; name = "High" }
     in
     let low_source =
       Req.Enterprise_managed { id = "req_low"; name = "Low" }
     in
     match
       compose
         [
           {
             Req.source = low_source;
             contents = "[features]\nbeta = true\n";
             base_dir = None;
           };
           {
             Req.source = high_source;
             contents = "[features]\nalpha = true\n";
             base_dir = None;
           };
         ]
     with
     | Ok (Some req) ->
         List.sort compare req.Req.feature_requirements
         = [ ("alpha", true); ("beta", true) ]
         && Req.field_source req "features"
            = Req.Composite [ high_source; low_source ]
     | _ -> false);

  check "mcp_requirements_use_regular_toml_merge"
    (composed_eq
       [
         layer "req_low"
           "[mcp_servers.shared.identity]\ncommand = 'low-mcp'\n\
            [mcp_servers.low.identity]\n\
            url = 'https://low.example.com/mcp'\n";
         layer "req_high"
           "[mcp_servers.shared.identity]\ncommand = 'high-mcp'\n";
       ]
       "[mcp_servers.low.identity]\n\
        url = 'https://low.example.com/mcp'\n\
        [mcp_servers.shared.identity]\ncommand = 'high-mcp'\n");

  check "browser_and_computer_use_requirements_use_regular_toml_merge"
    (let low =
       "allow_browser_and_computer_use = true\n[browser_use]\n\
        allow_history_access = true\n\
        allow_global_persistent_approval = true\n\
        [browser_use.default_origin_policy]\naccess = 'allow'\n\
        access_approval_lifetime = 'thread'\n\
        [browser_use.origins.'https://example.com']\naccess = 'deny'\n\
        downloads = 'allow'\n[computer_use]\n\
        allow_locked_computer_use = true\ndefault_app_access = 'allow'\n\
        [computer_use.macos.bundle_ids]\n'com.apple.Safari' = 'deny'\n\
        [computer_use.windows.aumids]\n\
        'Microsoft.Paint_8wekyb3d8bbwe!App' = 'allow'\n"
     in
     let high =
       "allow_browser_and_computer_use = false\n[browser_use]\n\
        allow_history_access = false\n\
        allow_global_persistent_approval = false\n\
        [browser_use.default_origin_policy]\n\
        persistent_approval = false\naccess_approval_lifetime = 'turn'\n\
        [browser_use.origins.'https://example.com']\ndownloads = 'deny'\n\
        uploads = 'deny'\n[computer_use]\n\
        allow_persistent_approval = false\n\
        [computer_use.macos.bundle_ids]\n'com.apple.Safari' = 'allow'\n\
        [[computer_use.windows.exes]]\npublisher_name = 'CN=Google LLC'\n\
        product_name = 'Google Chrome'\nbinary_name = 'chrome.exe'\n\
        access = 'deny'\n"
     in
     let expected =
       "allow_browser_and_computer_use = false\n[browser_use]\n\
        allow_history_access = false\n\
        allow_global_persistent_approval = false\n\
        [browser_use.default_origin_policy]\naccess = 'allow'\n\
        persistent_approval = false\naccess_approval_lifetime = 'turn'\n\
        [browser_use.origins.'https://example.com']\naccess = 'deny'\n\
        downloads = 'deny'\nuploads = 'deny'\n[computer_use]\n\
        allow_locked_computer_use = true\n\
        allow_persistent_approval = false\ndefault_app_access = 'allow'\n\
        [computer_use.macos.bundle_ids]\n'com.apple.Safari' = 'allow'\n\
        [computer_use.windows.aumids]\n\
        'Microsoft.Paint_8wekyb3d8bbwe!App' = 'allow'\n\
        [[computer_use.windows.exes]]\npublisher_name = 'CN=Google LLC'\n\
        product_name = 'Google Chrome'\nbinary_name = 'chrome.exe'\n\
        access = 'deny'\n"
     in
     match compose [ layer "low" low; layer "high" high ] with
     | Ok (Some req) ->
         let rec sort_value = function
           | T.Table entries ->
               T.Table
                 (List.sort compare
                    (List.map (fun (k, v) -> (k, sort_value v)) entries))
           | T.Array items -> T.Array (List.map sort_value items)
           | other -> other
         in
         sort_value (Req.requirements_into_toml req)
         = sort_value (parse expected)
     | _ -> false);


  check "webmcp_requirements_preserve_managed_layer_precedence"
    (List.for_all
       (fun (lower, higher, expected) ->
         composed_get [ "browser_use"; "allow_webmcp" ]
           [
             layer "req_low"
               (Printf.sprintf "[browser_use]\nallow_webmcp = %s\n" lower);
             layer "req_high" higher;
           ]
         = Some (T.Boolean expected))
       [
         ("true", "[browser_use]\n", true);
         ("false", "[browser_use]\n", false);
         ("true", "[browser_use]\nallow_webmcp = false\n", false);
         ("false", "[browser_use]\nallow_webmcp = true\n", true);
       ]);

  check "browser_network_bypass_requirements_preserve_managed_layer_precedence"
    (List.for_all
       (fun (lower, higher, expected) ->
         composed_get
           [ "browser_use"; "bypass_network_sandbox_policy" ]
           [
             layer "req_low"
               (Printf.sprintf
                  "[browser_use]\nbypass_network_sandbox_policy = %s\n" lower);
             layer "req_high" higher;
           ]
         = Some (T.Boolean expected))
       [
         ("true", "[browser_use]\n", true);
         ("false", "[browser_use]\n", false);
         ( "true",
           "[browser_use]\nbypass_network_sandbox_policy = false\n",
           false );
         ( "false",
           "[browser_use]\nbypass_network_sandbox_policy = true\n",
           true );
       ]);
  check "windows_requirements_use_regular_toml_merge"
    (composed_eq
       [
         layer "req_low"
           "[windows]\nallowed_sandbox_implementations = ['unelevated']\n";
         layer "req_high"
           "[windows]\nallowed_sandbox_implementations = ['elevated']\n";
       ]
       "[windows]\nallowed_sandbox_implementations = ['elevated']\n");
  check "parse_error_names_layer"
    (let prefix =
       "failed to parse requirements layer enterprise-managed \
        requirements Bad layer (req_bad): "
     in
     (* per-layer deserialize is the full ConfigRequirementsToml
        validation: fields decode_requirements used to default
        silently now fail naming the layer, exactly *)
     List.for_all
       (fun (src, message) ->
         composed_err_exact
           [ named_layer "req_bad" "Bad layer" src ]
           (prefix ^ message))
       [
         ( "allowed_approval_policies = [1]\n",
           "invalid type: integer `1`, expected a string for \
            `allowed_approval_policies`" );
         ( "default_permissions = 7\n",
           "invalid type: integer `7`, expected a string for `default_permissions`" );
         ( "enforce_residency = 'eu'\n",
           "unknown variant `eu` for `enforce_residency`, expected `us`" );
         ( "allowed_sandbox_modes = ['bogus']\n",
           "unknown variant `bogus` for `allowed_sandbox_modes`" );
         ( "allowed_web_search_modes = 'live'\n",
           "invalid type: string \"live\", expected a list of strings for \
            `allowed_web_search_modes`" );
         ( "allowed_approval_policies = [{granular = \
            {sandbox_approval = true}}]\n",
           "missing field `rules` in granular approval config" );
         ( "allowed_permission_profiles = {a = 1}\n",
           "invalid type for `allowed_permission_profiles.a`, expected a \
            boolean" );
         ( "computer_use = 7\n",
           "invalid type: integer `7`, expected a table for `computer_use`" );
         ( "[features]\na = true\n[feature_requirements]\nb = false\n",
           "duplicate field `features` in requirements.toml" );
         ( "[otel]\nbogus = 1\n", "unknown field `bogus` in otel" );
         ( "[windows]\nallow_mxc = 'yes'\n",
           "invalid type: string \"yes\", expected a boolean for `windows.allow_mxc`" );
         ( "[models.new_thread]\nmodel = 7\n",
           "invalid type: integer `7`, expected a string for `models.new_thread.model`" );
         ( "workspace_announcements = [{id = 'x'}]\n",
           "workspace_announcements[0].message must be a string" );
         ( "[auto_review]\nrequired_on_models = [1]\n",
           "invalid type: integer `1`, expected a string for \
            `auto_review.required_on_models`" );
         ( "[feedback]\nenabled = 'yes'\n",
           "invalid type: string \"yes\", expected a boolean for `feedback.enabled`" );
         (* round 20: nested domain shapes name their layer too *)
         ( "[network_proxy]\nenabled = 'yes'\n",
           "invalid type: string \"yes\", expected a boolean for \
            `network_proxy.enabled`" );
         ( "[hooks]\nmanaged_dir = 1\n",
           "invalid type: integer `1`, expected a string for `hooks.managed_dir`" );
         ( "[mcp_servers.docs]\ndescription = 'x'\n",
           "missing field `identity`" );
         ( "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}], \
            decision = 'bogus'}]\n",
           "unknown variant `bogus` for `rules.prefix_rules.decision`, \
            expected `allow`, `prompt`, `prompt-user`, `forbidden`" );
         ("plugins = 7\n", "invalid type: integer `7`, expected a map");
         ( "permissions = 7\n",
           "invalid type: integer `7`, expected a table for `permissions`" );
       ]
     (* a higher layer overriding the field does not rescue an
        ill-typed lower layer *)
     && composed_err_exact
          [
            named_layer "req_bad" "Bad layer" "default_permissions = 7\n";
            named_layer "req_good" "Good layer"
              "default_permissions = 'safe'\n";
          ]
          (prefix
         ^ "invalid type: integer `7`, expected a string for \
            `default_permissions`")
     (* unknown top-level keys stay ignored per layer *)
     && composed_get [ "allow_login_shell" ]
          [
            named_layer "req_ok" "Ok layer"
              "future_field = {nested = 1}\nallow_login_shell = false\n";
          ]
        = Some (T.Boolean false));

  check "marketplace_allowed_sources_use_default_toml_merge"
    (let low =
       "[marketplaces]\nrestrict_to_allowed_sources = true\n\
        [marketplaces.allowed_sources.shared]\nsource = 'git'\n\
        url = 'https://github.com/example/old.git'\nref = 'main'\n\
        [marketplaces.allowed_sources.other]\nsource = 'git'\n\
        url = 'https://github.com/example/other.git'\n"
     in
     let high = "[marketplaces.allowed_sources.shared]\nref = 'release'\n" in
     let layers = [ layer "low" low; layer "high" high ] in
     let get path = composed_get path layers in
     get [ "marketplaces"; "restrict_to_allowed_sources" ]
     = Some (T.Boolean true)
     && get [ "marketplaces"; "allowed_sources"; "shared"; "source" ]
        = Some (T.String "git")
     && get [ "marketplaces"; "allowed_sources"; "shared"; "url" ]
        = Some (T.String "https://github.com/example/old.git")
     && get [ "marketplaces"; "allowed_sources"; "shared"; "ref" ]
        = Some (T.String "release")
     && get [ "marketplaces"; "allowed_sources"; "other"; "source" ]
        = Some (T.String "git")
     && get [ "marketplaces"; "allowed_sources"; "other"; "url" ]
        = Some (T.String "https://github.com/example/other.git"));
  check "marketplace_source_switch_uses_default_toml_merge"
    (* default TOML merge: switching source to host_pattern keeps
       the lower git url/ref leaves (no source-kind replacement) *)
    (composed_eq
       [
         layer "low"
           "[marketplaces.allowed_sources.company]\nsource = 'git'\n\
            url = 'https://github.com/example/plugins.git'\nref = 'main'\n";
         layer "high"
           "[marketplaces.allowed_sources.company]\n\
            source = 'host_pattern'\n\
            host_pattern = '^github\\.example\\.com$'\n";
       ]
       "[marketplaces.allowed_sources.company]\n\
        source = 'host_pattern'\n\
        url = 'https://github.com/example/plugins.git'\nref = 'main'\n\
        host_pattern = '^github\\.example\\.com$'\n");
  check "marketplace_allowed_source_rejects_unknown_fields"
    (let bad =
       "[marketplaces]\nrestrict_to_allowed_sources = true\n\
        [marketplaces.allowed_sources.invalid]\nsource = 'git'\n\
        url = 'https://github.com/example/plugins.git'\nreff = 'main'\n"
     in
     Typed.validate_requirements_toml (parse bad)
     = Error "unknown field `reff` in marketplaces.allowed_sources"
     && composed_err_exact
          [ named_layer "req_bad" "Bad marketplace layer" bad ]
          "failed to parse requirements layer enterprise-managed \
           requirements Bad marketplace layer (req_bad): unknown field \
           `reff` in marketplaces.allowed_sources"
     && valid
          "[marketplaces]\nrestrict_to_allowed_sources = true\n\
           [marketplaces.allowed_sources.ok]\nsource = 'git'\n\
           url = 'https://github.com/example/plugins.git'\nref = 'main'\n"
     && List.for_all valid
          [
            "[marketplaces.allowed_sources.a]\nsource = 'host_pattern'\n\
             host_pattern = '^x$'\n";
            "[marketplaces.allowed_sources.a]\nsource = 'local'\n\
             path = '/srv/plugins'\n";
          ]
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "[marketplaces.allowed_sources.a]\nsource = 'svn'\n",
              "unknown variant `svn` for \
               `marketplaces.allowed_sources.a.source`, expected `git`, \
               `host_pattern`, `local`" );
            ( "[marketplaces.allowed_sources.a]\nurl = 1\n",
              "invalid type: integer `1`, expected a string for \
               `marketplaces.allowed_sources.a.url`" );
            ( "[marketplaces.allowed_sources.a]\nref = 1\n",
              "invalid type: integer `1`, expected a string for \
               `marketplaces.allowed_sources.a.ref`" );
            ( "[marketplaces.allowed_sources.a]\nhost_pattern = 1\n",
              "invalid type: integer `1`, expected a string for \
               `marketplaces.allowed_sources.a.host_pattern`" );
            ( "[marketplaces.allowed_sources.a]\npath = 1\n",
              "invalid type: integer `1`, expected a string for \
               `marketplaces.allowed_sources.a.path`" );
            ( "[marketplaces]\nallowed_sources = []\n",
              "invalid type for `marketplaces.allowed_sources`" );
            ( "[marketplaces.allowed_sources]\na = 1\n",
              "invalid type: integer `1`, expected a table for \
               `marketplaces.allowed_sources.a`" );
          ]);
  check "provider_auth_fragments_merge_without_losing_source_paths_or_explicit_values"
    (List.for_all
       (fun (cwd_override, expected_cwd) ->
         match
           Req.compose_requirements ~hostname:None
             [
               {
                 Req.source =
                   Req.Enterprise_managed { id = "low"; name = "Command" };
                 contents =
                   "[model_providers.gateway]\nname = 'Gateway'\n\
                    [model_providers.gateway.auth]\ncommand = 'get-token'\n\
                    args = ['--token']\ncwd = 'auth'\ntimeout_ms = 7000\n\
                    refresh_interval_ms = 12345\n";
                 base_dir = Some "/low";
               };
               {
                 Req.source =
                   Req.Enterprise_managed { id = "high"; name = "Timeout" };
                 contents =
                   "[model_providers.gateway.auth]\ntimeout_ms = 10000\n"
                   ^ cwd_override;
                 base_dir = Some "/high";
               };
             ]
         with
         | Ok (Some req) ->
             let auth key =
               T.get_path [ "model_providers"; "gateway"; "auth"; key ]
                 req.Req.raw
             in
             T.get_path [ "model_providers"; "gateway"; "name" ] req.Req.raw
             = Some (T.String "Gateway")
             && auth "command" = Some (T.String "get-token")
             && auth "args" = Some (T.Array [ T.String "--token" ])
             && auth "cwd" = Some (T.String expected_cwd)
             && auth "timeout_ms" = Some (T.Integer 10000L)
             && auth "refresh_interval_ms" = Some (T.Integer 12345L)
         | _ -> false)
       [
         ("", "/low/auth");
         ("cwd = 'other-auth'\n", "/high/other-auth");
         ("cwd = '/low'\n", "/low");
       ]);
  check "local_marketplace_path_is_not_resolved_during_requirements_merge"
    (match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source =
               Req.Enterprise_managed
                 { id = "req_local"; name = "Local marketplace path" };
             contents =
               "[marketplaces]\nrestrict_to_allowed_sources = true\n\
                [marketplaces.allowed_sources.local]\nsource = 'local'\n\
                path = '../plugins'\n";
             base_dir = Some "/base";
           };
         ]
     with
     | Ok (Some req) ->
         canon req.Req.raw
         = canon
             (parse
                "[marketplaces]\nrestrict_to_allowed_sources = true\n\
                 [marketplaces.allowed_sources.local]\nsource = 'local'\n\
                 path = '../plugins'\n")
     | _ -> false);
  check "extension_headers_replace_lower_priority_lists_including_explicit_empty"
    (List.for_all
       (fun higher ->
         composed_eq
           [
             layer "low"
               "[browser_use.extension]\n\
                request_headers = [{ name = 'x-old', value = 'old' }]\n";
             layer "high" higher;
           ]
           higher)
       [
         "[browser_use.extension]\nrequest_headers = []\n";
         "[browser_use.extension]\n\
          request_headers = [{ name = 'x-managed', \
          value = '{{session_id}}' }]\n";
       ]);
  check "mdm_gateway_replaces_system_enrollment_as_a_unit"
    (let system =
       system_layer
         ("[gateway]\nname = 'Acme Gateway'\n\
           base_url = 'https://old.example'\n[gateway.auth]\n\
           resource = 'old-audience'\n" ^ gateway_auth)
     in
     composed_get [ "model_provider" ] [ system ]
     = Some (T.String "gateway")
     && composed_get [ "model_providers"; "gateway"; "name" ] [ system ]
        = Some (T.String "Acme Gateway")
     &&
     let layers =
       [ system; layer "remote" "allow_login_shell = false\n"; mdm_gateway ]
     in
     composed_get [ "allow_login_shell" ] layers = Some (T.Boolean false)
     && composed_get [ "model_provider" ] layers
        = Some (T.String "gateway")
     && composed_get [ "allowed_model_providers" ] layers
        = Some (T.Array [ T.String "gateway" ])
     && composed_get [ "config_server"; "base_url" ] layers
        = Some (T.String "https://new.example/team")
     && composed_get [ "config_server"; "oauth"; "client_id" ] layers
        = Some (T.String "native-client")
     && composed_get [ "model_providers"; "gateway"; "name" ] layers
        = Some (T.String "Gateway")
     && composed_get [ "model_providers"; "gateway"; "base_url" ] layers
        = Some (T.String "https://new.example/team/v1")
     && composed_get
          [ "model_providers"; "gateway"; "model_catalog_url" ]
          layers
        = Some (T.String "https://new.example/team/v1/models")
     && composed_get [ "model_providers"; "gateway"; "usage_url" ] layers
        = Some (T.String "https://new.example/team/v1/usage/me")
     && composed_get [ "model_providers"; "gateway"; "wire_api" ] layers
        = Some (T.String "responses")
     && composed_get
          [ "model_providers"; "gateway"; "requires_openai_auth" ]
          layers
        = Some (T.Boolean false)
     && composed_get
          [ "model_providers"; "gateway"; "gateway_oauth"; "client_id" ]
          layers
        = Some (T.String "native-client"));
  check "mdm_gateway_accepts_server_providers_without_trusting_a_lower_local_file"
    (let system =
       system_layer
         "chatgpt_base_url = 'https://local.example'\n\
          allowed_model_providers = ['local']\n\
          [model_providers.company]\nname = 'Local'\n\
          base_url = 'https://local.example'\n"
     in
     let cloud =
       layer "remote"
         "allowed_model_providers = ['company', 'gateway', 'openai']\n\
          [model_providers.company]\nname = 'Company'\n"
     in
     let policy = [ system; cloud; mdm_gateway ] in
     let empty =
       [ system; cloud; mdm_gateway_with "allowed_model_providers = []\n" ]
     in
     composed_get [ "allowed_model_providers" ] policy
     = Some
         (T.Array
            [ T.String "gateway"; T.String "company"; T.String "openai" ])
     && composed_get [ "allowed_model_providers" ] empty
        = composed_get [ "allowed_model_providers" ] policy
     && composed_get [ "chatgpt_base_url" ] policy = None
     && composed_get [ "model_provider" ] policy = None
     && composed_get [ "model_providers"; "company"; "base_url" ] policy
        = None
     && composed_get [ "model_providers"; "company"; "name" ] policy
        = Some (T.String "Company"));
  check "mdm_gateway_falls_back_only_for_a_stale_saved_provider"
    (let cloud =
       layer "remote" "allowed_model_providers = ['openai']\n"
     in
     let mdm = mdm_gateway_with "allowed_model_providers = []\n" in
     (* gateway first, server list extends; a saved selection
        outside the allowlist is not pinned by composition *)
     composed_get [ "allowed_model_providers" ] [ cloud; mdm ]
     = Some (T.Array [ T.String "gateway"; T.String "openai" ])
     && composed_get [ "model_provider" ] [ cloud; mdm ] = None
     (* gateway-only enrollment pins the selection *)
     && composed_get [ "model_provider" ] [ mdm ]
        = Some (T.String "gateway"));
  check "mdm_gateway_combines_its_providers_with_only_the_effective_server_list"
    (let baseline =
       named_layer "base" "Baseline" "allowed_model_providers = ['removed']\n"
     in
     let cloud =
       named_layer "remote" "Policy"
         "allowed_model_providers = ['shared', 'gateway', 'openai']\n"
     in
     let mdm =
       mdm_gateway_with
         "allowed_model_providers = ['company', 'shared']\n\
          model_provider = 'gateway'\n"
     in
     match compose [ baseline; cloud; mdm ] with
     | Ok (Some req) ->
         T.get_path [ "allowed_model_providers" ] req.Req.raw
         = Some
             (T.Array
                [
                  T.String "gateway";
                  T.String "company";
                  T.String "shared";
                  T.String "openai";
                ])
         (* upstream source = composite([mdm, cloud]): only the
            effective server list extends MDM, the baseline list that
            the server replaced contributes nothing *)
         && Req.field_source req "allowed_model_providers"
            = Req.Composite
                [
                  Req.Mdm_managed_preferences
                    {
                      domain = "com.openai.codex";
                      key = "requirements_toml_base64";
                    };
                  Req.Enterprise_managed { id = "remote"; name = "Policy" };
                ]
         (* into_toml allows_model_provider: the gateway pin admits
            gateway and rejects openai despite the allowlist *)
         && T.get_path [ "model_provider" ] req.Req.raw
            = Some (T.String "gateway")
     | _ -> false);
  check "gateway_keeps_provider_auth_out_of_config_server_oauth"
    (List.for_all
       (fun (opt_in, requires_openai_auth) ->
         let entry =
           mdm_layer
             ("[gateway]\nbase_url = 'https://gateway.example'\n" ^ opt_in
            ^ "[gateway.auth]\n" ^ gateway_auth
            ^ "[gateway.auth.delivery]\nkind = 'header'\n\
               name = 'X-Gateway-Authorization'\n")
         in
         composed_get [ "config_server"; "base_url" ] [ entry ]
         = Some (T.String "https://gateway.example")
         && composed_get [ "config_server"; "oauth"; "client_id" ] [ entry ]
            = Some (T.String "native-client")
         && composed_get [ "config_server"; "oauth"; "delivery" ] [ entry ]
            = None
         && composed_get
              [ "model_providers"; "gateway"; "requires_openai_auth" ]
              [ entry ]
            = Some (T.Boolean requires_openai_auth)
         && composed_get [ "model_providers"; "gateway"; "usage_url" ]
              [ entry ]
            = Some (T.String "https://gateway.example/v1/usage/me")
         && composed_get
              [
                "model_providers";
                "gateway";
                "gateway_oauth";
                "delivery";
                "name";
              ]
              [ entry ]
            = Some (T.String "X-Gateway-Authorization"))
       [ ("", false); ("requires_openai_auth = true\n", true) ]);
  check "remote_requirements_cannot_enroll_or_reroute_gateway"
    (List.for_all
       (fun (contents, field) ->
         composed_err_exact
           [ mdm_gateway; layer "remote" contents ]
           field)
       [
         ( "[gateway]\nbase_url = 'https://other.example'\n",
           "failed to parse requirements layer enterprise-managed \
            requirements Layer remote (remote): gateway may only be \
            configured in local managed requirements" );
         ( "model_provider = 'other'\n",
           "failed to compose requirements field `model_provider` \
            between MDM com.openai.codex:requirements_toml_base64 and \
            enterprise-managed requirements Layer remote (remote): \
            model_provider must be gateway or listed in \
            allowed_model_providers" );
         ( "[model_providers.gateway]\n\
            base_url = 'https://other.example/v1'\n",
           "failed to compose requirements field \
            `model_providers.gateway` between MDM \
            com.openai.codex:requirements_toml_base64 and \
            enterprise-managed requirements Layer remote (remote): \
            [gateway] supplies model_providers.gateway; remove the \
            separate requirement" );
       ]);
  check "gateway_accepts_loopback_http"
    (let entry =
       mdm_layer
         ("[gateway]\nbase_url = 'http://127.0.0.1:8887'\n\
           [gateway.auth]\n" ^ gateway_auth)
     in
     composed_get [ "config_server"; "base_url" ] [ entry ]
     = Some (T.String "http://127.0.0.1:8887"));
  check "gateway_rejects_invalid_enrollment"
    (let named_gateway name =
       "[gateway]\nname = '" ^ name
       ^ "'\nbase_url = 'https://gateway.example'\n[gateway.auth]\n"
       ^ gateway_auth
     in
     List.for_all
       (fun (contents, error) ->
         composed_err_exact [ mdm_layer contents ] error)
       [
         (named_gateway " ",
          "failed to parse requirements layer MDM com.openai.codex:requirements_toml_base64: gateway.name must be a non-empty, \
           non-reserved provider name");
         ( "[gateway]\nbase_url = 'https://gateway.example'\n\
            [gateway.auth]\n\
            authorization_url = 'https://login.example/authorize'\n",
           "failed to parse requirements layer MDM com.openai.codex:requirements_toml_base64: gateway.auth: OAuth settings with both \
            authorization_url and token_url (and client_id), or \
            neither endpoint for discovery" );
         ( "[gateway]\nbase_url = 'https://gateway.example'\n\
            [gateway.auth]\nclient_di = 'typo'\n",
           "failed to parse requirements layer MDM com.openai.codex:requirements_toml_base64: gateway.auth: OAuth settings with both \
            authorization_url and token_url (and client_id), or \
            neither endpoint for discovery" );
         ( "[gateway]\nbase_url = 'https://gateway.example'\n\
            requires_openai_auth = true\n[gateway.auth]\n" ^ gateway_auth,
           "failed to parse requirements layer MDM com.openai.codex:requirements_toml_base64: Header conflict. Codex is configured to send both \
            the model provider credential and the gateway token in \
            the Authorization header. Set gateway_oauth.delivery to \
            a different header or cookie that your gateway accepts \
            for its token." );
         (named_gateway "OpenAI",
          "failed to parse requirements layer MDM com.openai.codex:requirements_toml_base64: gateway.name must be a non-empty, \
           non-reserved provider name");
         (named_gateway "Azure",
          "failed to parse requirements layer MDM com.openai.codex:requirements_toml_base64: gateway.name must be a non-empty, \
           non-reserved provider name");
         ( "[gateway]\nbase_url = 'http://gateway.example'\n\
            [gateway.auth]\n" ^ gateway_auth,
           "failed to parse requirements layer MDM com.openai.codex:requirements_toml_base64: gateway must use HTTPS (or loopback HTTP), \
            without userinfo or a fragment" );
         ( "[config_server]\nbase_url = 'https://other.example'\n\
            [gateway]\nbase_url = 'https://gateway.example'\n\
            [gateway.auth]\n" ^ gateway_auth,
           "failed to compose requirements field `config_server` \
            between MDM com.openai.codex:requirements_toml_base64 \
            and MDM com.openai.codex:requirements_toml_base64: \
            [gateway] supplies config_server; remove the separate \
            requirement" );
       ]
     (* round 20: gateway / config_server / permissions /
        model_providers shapes also fail the typed deserialize
        directly, with the same wording composition surfaces *)
     && List.for_all
          (fun (src, message) -> invalid_exact src message)
          [
            ( "gateway = 7\n",
              "invalid type: integer `7`, expected struct \
               GatewayRequirementsToml" );
            ( "[gateway]\nname = 'Gateway'\n",
              "missing field `base_url` in gateway" );
            ( "[gateway]\nbase_url = 7\n",
              "invalid type: integer `7`, expected a string for key `base_url`" );
            ( "[gateway]\nbase_url = 'https://gateway.example'\n\
               bogus = 1\n",
              "unknown field `bogus`, expected `name`, `base_url`, \
               `requires_openai_auth` or `auth`" );
            ( "[gateway]\nbase_url = 'https://gateway.example'\n\
               requires_openai_auth = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for \
               `gateway.requires_openai_auth`" );
            ( "[gateway]\nbase_url = 'https://gateway.example'\nname = 7\n",
              "invalid type: integer `7`, expected a string for `gateway.name`" );
            ( "[gateway]\nbase_url = 'https://gateway.example'\nauth = 7\n",
              "invalid type: integer `7`, expected struct GatewayAuth" );
            ( "[gateway]\nbase_url = 'http://gateway.example'\n",
              "gateway must use HTTPS (or loopback HTTP), without userinfo \
               or a fragment" );
            ( "config_server = 7\n",
              "invalid type: integer `7`, expected struct ConfigServer" );
            ("[config_server]\n", "missing field `base_url`");
            ( "[config_server]\nbase_url = 'https://cfg.example'\n\
               bogus = 1\n",
              "unknown field `bogus`, expected `base_url` or `oauth`" );
            ( "permissions = 7\n",
              "invalid type: integer `7`, expected a table for `permissions`" );
            ( "model_providers = 7\n",
              "invalid type: integer `7`, expected a table for `model_providers`" );
            ( "[model_providers]\nacme = 7\n",
              "invalid type: integer `7`, expected a table for `model_providers.acme`" );
          ]
     && List.for_all valid
          [
            "[gateway]\nbase_url = 'https://gateway.example'\n";
            "[config_server]\nbase_url = 'https://cfg.example'\n";
            "workload_grants = [{any = 'shape'}]\n";
          ]);
  check "higher_priority_config_server_replaces_previous_oauth_settings"
    (let layers =
       [
         {
           Req.source =
             Req.System_requirements_toml
               { file = "/tmp/requirements.toml" };
           contents =
             "[config_server]\n\
              base_url = 'https://old.example/settings'\n\
              [config_server.oauth]\n\
              authorization_url = 'https://login.old.example/authorize'\n\
              token_url = 'https://login.old.example/token'\n\
              client_id = 'old-client'\nscopes = ['policy.read']\n";
           base_dir = None;
         };
         {
           Req.source = Req.Legacy_managed_config_toml_from_mdm;
           contents =
             "[config_server]\n\
              base_url = 'https://new.example/settings'\n";
           base_dir = None;
         };
       ]
     in
     composed_eq layers
       "[config_server]\nbase_url = 'https://new.example/settings'\n"
     &&
     match compose layers with
     | Ok (Some req) ->
         Req.field_source req "config_server"
         = Req.Legacy_managed_config_toml_from_mdm
     | _ -> false);
  check "fetched_policy_cannot_change_config_server"
    (composed_err_exact
       [
         layer "remote"
           "[config_server]\nbase_url = 'https://replacement.example/settings'\n";
       ]
       "failed to parse requirements layer enterprise-managed \
        requirements Layer remote (remote): config_server may only \
        be configured in local managed requirements")

(* ---------- loader/requirements_tests ---------- *)

let tmp_counter = ref 0

let make_tmp () =
  incr tmp_counter;
  let dir =
    Printf.sprintf "%s/occx-config-req-unit-%d-%d"
      (Filename.get_temp_dir_name ()) (Unix.getpid ()) !tmp_counter
  in
  Unix.mkdir dir 0o755;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let load_with_requirements requirements =
  let home = make_tmp () in
  write_file (home ^ "/requirements.toml") requirements;
  Loader.load
    {
      (Loader.default_options ~codex_home:home) with
      Loader.system_config_path = home ^ "/system.toml";
      system_requirements_path = home ^ "/requirements.toml";
      legacy_managed_config_path = home ^ "/managed_config.toml";
    }

let () =
  check "load_requirements_toml_produces_expected_constraints"
    (match
       load_with_requirements
         "allowed_approval_policies = ['never', 'on-request']\n\
          allowed_web_search_modes = ['cached']\nenforce_residency = 'us'\n\
          [features]\npersonality = true\n"
     with
    | Ok loaded -> (
        match loaded.Loader.requirements with
        | Some req ->
            req.Req.allowed_approval_policies
            = Some [ "never"; "on-request" ]
            && req.Req.allowed_web_search_modes = Some [ "cached" ]
            && req.Req.enforce_residency = Some "us"
            && req.Req.feature_requirements = [ ("personality", true) ]
            &&
            (match view (T.to_string req.Req.raw) with
            | Some v ->
                v.Typed.approval_default = "never"
                (* can_set approval: exactly never/on-request *)
                && v.Typed.approval_allowed = Some [ "never"; "on-request" ]
                && v.Typed.web_search_default = "cached"
                (* can_set web search: cached + always-allowed disabled,
                   live rejected *)
                && v.Typed.web_search_allowed = [ "disabled"; "cached" ]
                && v.Typed.enforce_residency = Some "us"
            | None -> false)
        | None -> false)
    | Error _ -> false);
  

  check "load_requirements_toml_resolves_deny_read_glob_against_parent"
    (match
       load_with_requirements
         "[permissions.filesystem]\ndeny_read = ['./sensitive/**/*.txt']\n"
     with
    | Ok loaded -> (
        match loaded.Loader.requirements with
        | Some req -> (
            match
              ( T.get_path [ "permissions"; "filesystem"; "deny_read" ]
                  req.Req.raw,
                Req.field_source req "permissions" )
            with
            | ( Some (T.Array [ T.String pattern ]),
                Req.System_requirements_toml { file } ) ->
                (* resolved against the requirements file's parent
                   directory, glob segments preserved verbatim *)
                pattern
                = Filename.dirname file ^ "/sensitive/**/*.txt"
            | _ -> false)
        | None -> false)
    | Error _ -> false);
  check "load_requirements_toml_resolves_deny_read_against_parent"
    (match
       load_with_requirements
         "[permissions.filesystem]\n\
          deny_read = ['./sensitive', '../shared/secret.txt']\n"
     with
    | Ok loaded -> (
        match loaded.Loader.requirements with
        | Some req -> (
            match
              T.get_path [ "permissions"; "filesystem"; "deny_read" ]
                req.Req.raw
            with
            | Some (T.Array [ T.String first; T.String second ]) ->
                (* exact resolution against the requirements parent,
                   .. normalized away *)
                (match Req.field_source req "permissions" with
                 | Req.System_requirements_toml { file } ->
                     first = Filename.dirname file ^ "/sensitive"
                     && second
                        = Filename.dirname (Filename.dirname file)
                          ^ "/shared/secret.txt"
                 | _ -> false)
            | _ -> false)
        | None -> false)
    | Error _ -> false);
  check "managed_browser_import_denial_survives_user_and_session_config"
    (let allow =
       "[in_app_browser]\nallow_external_browser_settings_import = true\n"
     in
     let deny =
       "[in_app_browser]\nallow_external_browser_settings_import = false\n"
     in
     let home = make_tmp () in
     write_file (home ^ "/requirements.toml") allow;
     write_file (home ^ "/config.toml") allow;
     match
       Loader.load
         {
           (Loader.default_options ~codex_home:home) with
           Loader.system_config_path = home ^ "/system.toml";
           system_requirements_path = home ^ "/requirements.toml";
           legacy_managed_config_path = home ^ "/managed_config.toml";
           session_overrides =
             [
               ( "in_app_browser.allow_external_browser_settings_import",
                 T.Boolean true );
             ];
           extra_requirements_layers =
             [
               {
                 Req.source =
                   Req.Enterprise_managed
                     { id = "workspace"; name = "Workspace policy" };
                 contents = deny;
                 base_dir = None;
               };
               {
                 Req.source =
                   Req.Enterprise_managed
                     { id = "workspace"; name = "Workspace policy" };
                 contents = "[in_app_browser]\n";
                 base_dir = None;
               };
             ];
         }
     with
     | Ok loaded -> (
         match loaded.Loader.requirements with
         | Some req ->
             T.get_path
               [ "in_app_browser"; "allow_external_browser_settings_import" ]
               req.Req.raw
             = Some (T.Boolean false)
             && Req.field_source req "in_app_browser"
                = Req.Enterprise_managed
                    { id = "workspace"; name = "Workspace policy" }
         | None -> false)
     | Error _ -> false);
  check "ignoring_login_requirements_preserves_local_auth_backend_requirements"
    (let filtered =
       Surface.ignore_login_requirements
         (parse
            "allowed_login_methods = ['chatgpt']\n\
             allowed_chatgpt_workspaces = ['managed-workspace']\n\
             cli_auth_credentials_store = 'keyring'\n\
             chatgpt_base_url = 'https://managed.example/backend-api/'\n")
     in
     T.get "allowed_login_methods" filtered = None
     && T.get "allowed_chatgpt_workspaces" filtered = None
     && T.get "cli_auth_credentials_store" filtered
        = Some (T.String "keyring")
     && T.get "chatgpt_base_url" filtered
        = Some (T.String "https://managed.example/backend-api/"));
  check "guardian_refresh_validates_fallback_after_merging_retained_layers"
    (let pin = "/home/models.json" in
     let stack =
       Guardian.make_stack
         ~layers:
           [
             LS.make_layer
               (LS.Enterprise_managed { id = "workspace"; name = "Workspace" })
               (parse "[auto_review]\npolicy = 'old policy'\n");
             LS.make_layer LS.Session_flags
               (parse "model = 'session-model'\n");
           ]
         ~requirements:
           (parse
              (Printf.sprintf
                 "model_catalog_json = '%s'\nallow_login_shell = false\n"
                 pin))
     in
     let bundle_layers =
       [
         layer "req"
           "model_catalog_json = 'models.json'\n\
            allowed_approvals_reviewers = ['auto_review']\n";
       ]
     in
     let bundle_layers =
       List.map
         (fun (entry : Req.requirements_layer_entry) ->
           { entry with base_dir = Some "/home" })
         bundle_layers
     in
     match
       Guardian.load_guardian_policy_snapshot
         {
           Guardian.enterprise_fragments =
             [
               ("a", "A", "model = 'irrelevant'\n");
               ("b", "B", "auto_review = 1\n");
               ("c", "C", "auto_review.policy = 'lower priority'\n");
             ];
           legacy_managed_file =
             Some ("/home/managed.toml", parse "sandbox_mode = 'invalid'\n");
           legacy_managed_mdm = None;
           requirements_layers = bundle_layers;
           applied_config_server = None;
           binding = Some "bundle-1";
           revision = 1L;
           ignore_managed_requirements = false;
         }
     with
     | Error _ -> false
     | Ok snapshot ->
         let before = LS.effective_config stack.Guardian.layers in
         let applied = Guardian.apply_guardian_policy stack snapshot in
         let retained =
           Guardian.retain_guardian_policy_from stack applied
         in
         Guardian.loaded_model_catalog_is_pinned applied
         && retained.Guardian.guardian_config
            = applied.Guardian.guardian_config
         && retained.Guardian.requirements = applied.Guardian.requirements
         && T.get "allowed_approvals_reviewers" applied.Guardian.requirements
            = Some (T.Array [ T.String "auto_review" ])
         && LS.effective_config applied.Guardian.layers = before
         && T.get "allow_login_shell" applied.Guardian.requirements
            = Some (T.Boolean false)
         && Guardian.guardian_config applied
            = Error
                "invalid type for auto_review: expected a table"
         &&
         (let local =
            Guardian.with_session_config applied
              (parse "auto_review.policy = 'local'\n")
          in
          Guardian.guardian_config local = Ok (Some "local"))
         &&
         (match
            Guardian.load_guardian_policy_snapshot
              {
                Guardian.enterprise_fragments = [];
                legacy_managed_file = None;
                legacy_managed_mdm = None;
                requirements_layers = [];
                applied_config_server = None;
                binding = None;
                revision = 2L;
                ignore_managed_requirements = false;
              }
          with
         | Error _ -> false
         | Ok removed ->
             let applied = Guardian.apply_guardian_policy applied removed in
             let retained =
               Guardian.retain_guardian_policy_from stack applied
             in
             (not (Guardian.loaded_model_catalog_is_pinned applied))
             && not (Guardian.loaded_model_catalog_is_pinned retained)
             && Guardian.guardian_config applied = Ok None));

  check "legacy_managed_config_backfill_includes_read_only_sandbox_mode"
    (Req.legacy_requirements_value
       (parse "sandbox_mode = 'workspace-write'\n")
     = T.Table
         [
           ( "allowed_sandbox_modes",
             T.Array [ T.String "read-only"; T.String "workspace-write" ] );
         ]);

  check "legacy_managed_config_backfill_allows_user_when_guardian_is_required"
    (Req.legacy_requirements_value
       (parse "approvals_reviewer = 'auto_review'\n")
     = T.Table
         [
           ( "allowed_approvals_reviewers",
             T.Array [ T.String "auto_review"; T.String "user" ] );
         ]);
  check "legacy_managed_config_backfill_preserves_user_only_approvals_reviewer"
    (match view "allowed_approvals_reviewers = ['user']\n" with
    | Some v -> v.Typed.reviewer_default = "user"
    | None -> false)

let registry =
  [
    "rejects_invalid_workspace_announcements";
    "exact_requirement_for_config_path_matches_overlapping_paths";
    "otel_requirements_project_exact_values_and_lock_only_managed_map_entries";
    "deserialize_allow_managed_hooks_only";
    "allow_managed_hooks_only_false_is_still_configured";
    "deserialize_managed_permission_profiles";
    "deserialize_allow_appshots";
    "filesystem_requirements_table_cannot_define_a_permission_profile";
    "network_requirements_table_cannot_define_a_permission_profile";
    "allow_appshots_false_is_still_configured";
    "allow_remote_control_false_is_still_configured";
    "deserialize_browser_and_computer_use_requirements";
    "browser_and_computer_use_leaf_requirements_are_not_empty";
    "deserialize_new_thread_model_defaults";
    "auto_review_required_for_model_matches_exact_provider_aliases";
    "deserialize_guardian_policy_config";
    "blank_guardian_policy_config_is_empty";
    "allowed_approvals_reviewers_is_not_empty";
    "deserialize_filesystem_deny_read_requirements";
    "deserialize_filesystem_deny_read_glob_requirements";
    "deserialize_allowed_approval_policies";
    "deserialize_allowed_approvals_reviewers";
    "deserialize_allowed_windows_sandbox_implementations";
    "empty_allowed_windows_sandbox_implementations_is_rejected";
    "allowed_windows_sandbox_implementations_prefer_elevated_fallback";
    "deserialize_legacy_allowed_approvals_reviewer";
    "empty_allowed_approvals_reviewers_is_rejected";
    "deserialize_allowed_sandbox_modes";
    "deserialize_remote_sandbox_config_requires_hostname_patterns_list";
    "remote_sandbox_config_first_match_overrides_top_level";
    "remote_sandbox_config_non_match_preserves_top_level";
    "remote_sandbox_config_does_not_override_higher_precedence_sandbox_modes";
    "single_or_empty_web_search_allowlist";
    "deserialize_feature_requirements";
    "deserialize_managed_hooks_requirements";
    "managed_hooks_constraint_rejects_drift";
    "network_proxy_and_experimental_network_are_equivalent_aliases";
    "permissions_network_requirements_are_preserved_as_constraints_with_source";
    "legacy_network_requirements_are_preserved_as_constraints_with_source";
    "mixed_legacy_and_canonical_network_requirements_are_rejected";
    "network_permission_containers_project_allowed_and_denied_entries";
    "deserialize_mcp_server_requirements";
    "deserialize_mcp_server_matcher_requirements";
    "invalid_mcp_server_requirement_regex_reports_the_server_name_and_source";
    "deserialize_plugin_mcp_server_requirements";
    "deserialize_plugin_mcp_server_matcher_requirement";
    "invalid_plugin_mcp_server_regex_reports_plugin_and_server_name";
    "deserialize_exec_policy_requirements";
    "exec_policy_error_includes_requirement_source";
    "composite_requirement_source_flattens_and_deduplicates_sources";
    "merge_unset_fields_copies_every_field_and_sets_sources";
    "merge_unset_fields_fills_missing_values";
    "merge_unset_fields_does_not_overwrite_existing_values";
    "merge_unset_fields_ignores_blank_guardian_override";
    "deserialize_apps_requirements";
    "deserialize_apps_tool_requirements";
    "app_tool_result_source_requirements_parse_and_merge";
    "merge_app_requirements_descending_unions_distinct_apps";
    "merge_app_requirements_descending_prefers_false_from_lower_precedence";
    "merge_app_requirements_descending_keeps_higher_true_when_lower_is_unset";
    "merge_app_requirements_descending_uses_lower_value_when_higher_missing";
    "merge_app_requirements_descending_preserves_higher_false_when_lower_missing_app";
    "merge_app_requirements_descending_preserves_higher_tool_approval_mode";
    "merge_app_requirements_descending_uses_lower_tool_approval_when_higher_missing";
    "merge_unset_fields_merges_apps_across_sources_with_enabled_evaluation";
    "merge_unset_fields_apps_empty_higher_source_does_not_block_lower_disables";
    "constraint_error_includes_requirement_source";
    "constraint_error_includes_composite_requirement_source";
    "constrained_fields_store_requirement_source";
    "merge_unset_fields_does_not_overwrite_existing_hooks";
    "only_the_host_can_supply_the_url_for_proxied_http_requirements";
    "command_matcher_matches_exact_positional_arguments";
    "regex_matcher_requires_a_full_value_match";
    "regex_matcher_allows_a_later_alternative_to_match_the_full_value";
    "regex_matcher_validation_rejects_expression_that_cannot_be_wrapped";
    "legacy_command_identity_keeps_ignoring_arguments";
    "requirement_deserializes_command_and_url_matcher_shapes";
    "requirement_rejects_matchers_outside_identity";
    "matcher_identity_rejects_unknown_fields";
    "identity_requirement_keeps_ignoring_unrelated_sibling_fields";
    "parses_single_prefix_rule_from_raw_toml";
    "parses_multiple_prefix_rules_from_raw_toml";
    "converts_rules_toml_into_internal_policy_representation";
    "head_any_of_expands_into_multiple_program_rules";
    "missing_decision_is_rejected";
    "allow_decision_is_rejected";
    "empty_prefix_rules_is_rejected";
    "network_maps_use_regular_toml_merge";
    "network_aliases_merge_with_layer_precedence_and_sources";
    "list_replacements_preserve_unrelated_keyed_hosts";
    "only_a_surviving_empty_allowlist_clears_keyed_grants";
    "wildcard_ports_revoke_local_exceptions_and_respect_the_surviving_deny_list";
    "ipv6_grants_and_denials_preserve_published_spellings";
    "layered_mirrors_must_agree_on_replacements_and_the_effective_allowlist";
    "mixed_network_tables_reject_socket_path_rules";
    "shadowed_allows_agree_across_network_spellings";
    "empty_network_allowlist_clears_inherited_allows";
    "network_surfaces_in_one_layer_must_agree";
    "remote_sandbox_config_is_applied_per_layer";
    "unmatched_remote_sandbox_config_does_not_shadow_lower_layers";
    "hostname_resolver_is_not_called_without_remote_sandbox_config";
    "hostname_resolver_is_called_once_for_multiple_remote_sandbox_layers";
    "rules_are_appended_in_priority_order";
    "hooks_append_groups_and_reject_conflicting_managed_dirs";
    "active_windows_managed_dir_conflicts_fail_closed";
    "inactive_hook_dir_conflicts_do_not_fail_composition";
    "permissions_deny_read_unions_while_profiles_use_regular_toml_merge";
    "managed_file_rules_preserve_denials_and_normalize_destinations";
    "permissions_network_merges_with_higher_precedence_filesystem_requirements";
    "deny_read_only_layers_do_not_leave_empty_permissions_tables";
    "empty_layers_compose_to_none";
    "higher_priority_workspace_announcements_replace_the_list_in_file_order";
    "allow_local_defaults_to_true_after_composition";
    "allow_local_rejects_non_boolean_requirements";
    "cloud_auth_requirements_do_not_override_local_or_discard_other_policy";
    "top_level_values_use_toml_priority";
    "new_thread_model_defaults_use_toml_priority";
    "auto_review_required_models_are_unioned_without_overwriting_new_thread_defaults";
    "relative_paths_resolve_against_their_own_layer_base";
    "provider_auth_fragments_merge_without_losing_source_paths_or_explicit_values";
    "otel_requirements_compose_exact_values_atomic_exporters_and_metadata";
    "otel_managed_headers_follow_each_exporters_owning_layer";
    "cloud_requirements_cannot_configure_daemon_updates";
    "otel_cloud_requirements_cannot_install_or_reschedule_a_helper";
    "provider_auth_missing_command_is_rejected_after_composition";
    "composition_strategy_applies_to_non_cloud_layers";
    "single_regular_layer_keeps_enterprise_managed_source";
    "regular_toml_merge_recurses_into_tables";
    "feature_aliases_merge_with_layer_precedence";
    "merged_table_source_is_composite_in_priority_order";
    "mcp_requirements_use_regular_toml_merge";
    "browser_and_computer_use_requirements_use_regular_toml_merge";
    "webmcp_requirements_preserve_managed_layer_precedence";
    "browser_network_bypass_requirements_preserve_managed_layer_precedence";
    "windows_requirements_use_regular_toml_merge";
    "parse_error_names_layer";
    "marketplace_allowed_sources_use_default_toml_merge";
    "marketplace_source_switch_uses_default_toml_merge";
    "marketplace_allowed_source_rejects_unknown_fields";
    "local_marketplace_path_is_not_resolved_during_requirements_merge";
    "extension_headers_replace_lower_priority_lists_including_explicit_empty";
    "mdm_gateway_replaces_system_enrollment_as_a_unit";
    "mdm_gateway_accepts_server_providers_without_trusting_a_lower_local_file";
    "mdm_gateway_falls_back_only_for_a_stale_saved_provider";
    "mdm_gateway_combines_its_providers_with_only_the_effective_server_list";
    "gateway_keeps_provider_auth_out_of_config_server_oauth";
    "remote_requirements_cannot_enroll_or_reroute_gateway";
    "gateway_accepts_loopback_http";
    "gateway_rejects_invalid_enrollment";
    "higher_priority_config_server_replaces_previous_oauth_settings";
    "fetched_policy_cannot_change_config_server";
    "load_requirements_toml_produces_expected_constraints";
    "load_requirements_toml_resolves_deny_read_against_parent";
    "load_requirements_toml_resolves_deny_read_glob_against_parent";
    "managed_browser_import_denial_survives_user_and_session_config";
    "ignoring_login_requirements_preserves_local_auth_backend_requirements";
    "guardian_refresh_validates_fallback_after_merging_retained_layers";
    "legacy_managed_config_backfill_includes_read_only_sandbox_mode";
    "legacy_managed_config_backfill_allows_user_when_guardian_is_required";
    "legacy_managed_config_backfill_preserves_user_only_approvals_reviewer";
  ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d requirements unit cases registered; %d checks executed, %d \
     failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
