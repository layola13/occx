(* Completeness deepening round 27 (2026-12-25): remote plugin
   detail / mutation / npm-source execution本体, semantic 1:1
   at 52baeae.  Transcribes the executing layer rounds 4/14/15
   left as root supply over supplied state:
   core-plugins/src/remote.rs detail half
   (fetch_remote_plugin_detail / with_download_urls /
   with_download_url_option, build_remote_plugin_detail with
   disabled-skill projection, fetch_remote_plugin_share_context,
   fetch_remote_plugin_skill_detail with the UnknownMarketplace
   gate and plugin-id/skill-name ladders,
   fetch_recommended_plugin_install_metadata 404 arm,
   app_declarations_from_remote_app_ids,
   effective_remote_plugin_apps_and_mcp_servers over
   app_mcp_routing.rs apply_app_mcp_routing_policy +
   apps_route_available + plugin_supports_apps and
   loader.rs plugin_app_declarations_from_value /
   connectors plugin_config parse, install_remote_plugin /
   with_install_attempt_id / inner, resolve_remote_plugin_
   uninstall_target with prompt_safe_plugin_description,
   uninstall_remote_plugin + remove_remote_plugin_cache over
   the real store layout incl. the legacy-id root,
   fetch_plugin_detail(_with_timeout) and
   remote_plugin_skill_detail_url segment encoding),
   core-plugins/src/npm_source.rs whole
   (materialize_npm_plugin_source(_with_command) staging
   tempdir, pack_npm_package real child process,
   find_npm_package_archive, read_npm_package_archive size
   gate, validate_npm_package_metadata, npm_command), and the
   plugin/src/lib.rs app_connector_ids_from_declarations dedupe
   those ride on.

   Detail / summary / target values leave as JSON with upstream
   field names; directory items cross as wire JSON.  HTTP sends
   ride the registered seam through
   Codex_plugin_fetch.send_and_decode with the send injectable;
   auth is the ensure_chatgpt_auth outcome plus api_auth_mode
   for the routing policy.  Cache removal and npm staging are
   real filesystem / child-process work.  Copy complete first;
   literals verbatim.  Credential header values are applied
   in-process only and never returned.  Overlap registered
   only: summary/interface/share-context shaping and PluginId
   rules from the round-27 catalog module, transport and error
   taxonomy from Codex_plugin_fetch, tar.gz unpack from
   Codex_provider_plugin_archive_reconcile_root_semantics;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module F = Codex_plugin_fetch
module C = Codex_provider_plugin_remote_catalog_execution_semantics
module A = Codex_provider_plugin_archive_reconcile_root_semantics

let registry_count = 42

let codex_provider_plugin_remote_detail_mutation_execution_registry_count =
  registry_count

let max_capability_summary_description_len = 1024
let npm_plugin_source_staging_dir = "plugins/.marketplace-plugin-source-staging"
let npm_plugin_source_max_archive_bytes = 50 * 1024 * 1024
let plugins_cache_dir = "plugins/cache"

let str_field = C.str_field
let opt_str_json = C.opt_str_json
let list_field = C.list_field
let string_list_field = C.string_list_field
let release_of = C.release_of

(* ---------- app declarations / routing ---------- *)

type app_declaration = {
  name : string;
  connector_id : string;
  category : string option;
}

let cleaned_category = function
  | None -> None
  | Some category ->
      let category = U.trim category in
      if category = "" then None else Some category

(* connectors/src/plugin_config.rs parse_plugin_app_config_value:
   {apps: {<name>: {id, category?}}} in IndexMap order; a shape
   error is a serde error *)
let parse_plugin_app_config_value value =
  match value with
  | J.Obj fields -> (
      match List.assoc_opt "apps" fields with
      | None -> Ok []
      | Some (J.Obj apps) ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | (name, app) :: rest -> (
                match str_field "id" app with
                | None -> Error "missing field `id`"
                | Some id ->
                    go
                      ({
                         name;
                         connector_id = id;
                         category =
                           cleaned_category (str_field "category" app);
                       }
                      :: acc)
                      rest)
          in
          go [] apps
      | Some _ -> Error "invalid type for `apps`")
  | _ -> Error "invalid type for plugin app config"

(* loader.rs plugin_app_declarations_from_value *)
let plugin_app_declarations_from_value value =
  match parse_plugin_app_config_value value with
  | Error _ -> []
  | Ok apps ->
      let apps =
        List.filter (fun app -> U.trim app.connector_id <> "") apps
      in
      let seen = ref [] in
      List.filter
        (fun app ->
          if List.mem app.connector_id !seen then false
          else begin
            seen := app.connector_id :: !seen;
            true
          end)
        apps

let app_declarations_from_remote_app_ids app_ids =
  List.map
    (fun app_id -> { name = app_id; connector_id = app_id; category = None })
    app_ids

let app_connector_ids_from_declarations declarations =
  let seen = ref [] in
  List.filter_map
    (fun app ->
      if List.mem app.connector_id !seen then None
      else begin
        seen := app.connector_id :: !seen;
        Some app.connector_id
      end)
    declarations

(* app_mcp_routing.rs: AuthMode::uses_codex_backend *)
let apps_route_available api_auth_mode =
  match api_auth_mode with
  | Some ("Chatgpt" | "ChatgptAuthTokens" | "AgentIdentity"
         | "PersonalAccessToken") ->
      true
  | _ -> false

let plugin_supports_apps ~format ~marketplace_name =
  format = "Legacy" || marketplace_name = F.remote_global_marketplace_name

let apply_app_mcp_routing_policy apps mcp_server_names ~api_auth_mode
    ~plugin_active =
  if not (apps_route_available api_auth_mode) then ([], mcp_server_names)
  else if plugin_active && apps <> [] then
    let names = List.map (fun app -> app.name) apps in
    (apps, List.filter (fun name -> not (List.mem name names)) mcp_server_names)
  else (apps, mcp_server_names)

let effective_remote_plugin_apps_and_mcp_servers release ~api_auth_mode =
  let app_declarations =
    match J.get "app_manifest" release with
    | Some (J.Obj _ as manifest) ->
        plugin_app_declarations_from_value manifest
    | Some manifest -> plugin_app_declarations_from_value manifest
    | None ->
        app_declarations_from_remote_app_ids
          (string_list_field "app_ids" release)
  in
  let mcp_servers =
    List.filter_map (fun s -> str_field "key" s)
      (list_field "mcp_servers" release)
  in
  let app_declarations, mcp_servers =
    apply_app_mcp_routing_policy app_declarations mcp_servers ~api_auth_mode
      ~plugin_active:true
  in
  let app_ids = app_connector_ids_from_declarations app_declarations in
  let mcp_server_names =
    List.sort_uniq String.compare mcp_servers
  in
  (app_ids, mcp_server_names)

(* Rust split_whitespace: Unicode White_Space property, not
   just ASCII space/tab/newline/carriage-return. *)
let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

let split_whitespace s =
  let words = ref [] and cur = Buffer.create 16 in
  let flush () =
    if Buffer.length cur > 0 then begin
      words := Buffer.contents cur :: !words;
      Buffer.clear cur
    end
  in
  let n = String.length s in
  let rec go i =
    if i < n then begin
      let cp, used = U.utf8_decode_at s i in
      (match cp with
       | Some cp when is_unicode_whitespace cp -> flush ()
       | _ -> Buffer.add_substring cur s i used);
      go (i + used)
    end
  in
  go 0;
  flush ();
  List.rev !words

let prompt_safe_plugin_description description =
  match description with
  | None -> None
  | Some description ->
      let words = split_whitespace description in
      let description = String.concat " " words in
      if description = "" then None
      else
        Some
          (U.utf8_take_chars max_capability_summary_description_len
             description)

(* ---------- detail fetch ---------- *)

let fetch_plugin_detail_with_timeout ~send ~config ~auth_headers plugin_id
    ~include_download_urls ~timeout_secs =
  match F.valid_base_url config with
  | Error e -> Error e
  | Ok () ->
      let query =
        if include_download_urls then
          [ ("includeDownloadUrls", "true") ]
        else []
      in
      let url =
        F.build_url config.F.chatgpt_base_url ("/ps/plugins/" ^ plugin_id)
          query
      in
      ignore timeout_secs;
      (match
         F.send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
           ~body:None
       with
       | Error e -> Error e
       | Ok json ->
           if str_field "id" json = None || str_field "name" json = None
           then
             Error
               (F.Decode_failed
                  { url; source = "invalid plugin detail response" })
           else Ok json)

let fetch_plugin_detail ~send ~config ~auth_headers plugin_id
    ~include_download_urls =
  fetch_plugin_detail_with_timeout ~send ~config ~auth_headers plugin_id
    ~include_download_urls
    ~timeout_secs:F.remote_plugin_catalog_timeout_secs

let build_remote_plugin_detail ~send ~now ~config ~auth_headers
    ~api_auth_mode scope marketplace_name plugin_id plugin =
  match
    C.fetch_installed_plugins_for_scope ~send ~now ~config ~auth_headers
      scope
  with
  | Error e -> Error e
  | Ok installed -> (
      let installed_plugin =
        List.find_opt
          (fun inst -> str_field "id" inst = Some plugin_id)
          installed
      in
      let disabled_skill_names =
        match installed_plugin with
        | Some inst -> string_list_field "disabled_skill_names" inst
        | None -> []
      in
      let release = release_of plugin in
      let skills =
        List.map
          (fun skill ->
            let name = Option.value (str_field "name" skill) ~default:"" in
            let interface = J.get "interface" skill in
            J.obj
              [
                ("name", J.str name);
                ( "description",
                  opt_str_json (str_field "description" skill) );
                ( "short_description",
                  opt_str_json
                    (Option.bind interface (fun i ->
                         str_field "short_description" i)) );
                ( "interface",
                  match C.remote_skill_interface_to_info interface with
                  | Some i -> i
                  | None -> J.null );
                ( "enabled",
                  J.bool (not (List.mem name disabled_skill_names)) );
              ])
          (list_field "skills" release)
      in
      let app_ids, mcp_servers =
        effective_remote_plugin_apps_and_mcp_servers release ~api_auth_mode
      in
      match C.build_remote_plugin_summary plugin installed_plugin with
      | Error e -> Error e
      | Ok summary ->
          let app_templates =
            List.map
              (fun template ->
                J.obj
                  [
                    ( "template_id",
                      opt_str_json (str_field "template_id" template) );
                    ("name", opt_str_json (str_field "name" template));
                    ( "description",
                      opt_str_json (str_field "description" template) );
                    ( "category",
                      opt_str_json (str_field "category" template) );
                    ( "canonical_connector_id",
                      opt_str_json
                        (str_field "canonical_connector_id" template) );
                    ( "logo_url",
                      opt_str_json (str_field "logo_url" template) );
                    ( "logo_url_dark",
                      opt_str_json (str_field "logo_url_dark" template) );
                    ( "materialized_app_ids",
                      J.arr
                        (List.map J.str
                           (string_list_field "materialized_app_ids"
                              template)) );
                    ("reason", opt_str_json (str_field "reason" template));
                  ])
              (list_field "app_templates" release)
          in
          Ok
            (J.obj
               [
                 ("scope", J.str (F.scope_api_value scope));
                 ("marketplace_name", J.str marketplace_name);
                 ( "marketplace_display_name",
                   J.str (F.scope_marketplace_display_name scope) );
                 ("summary", summary);
                 ("share_url", opt_str_json (str_field "share_url" plugin));
                 ( "description",
                   opt_str_json
                     (C.non_empty_string (str_field "description" release))
                 );
                 ( "release_version",
                   opt_str_json (str_field "version" release) );
                 ( "archive_download",
                   match J.get "archive_download" release with
                   | Some v -> v
                   | None -> (
                       (* flattened RemotePluginArchiveDownload *)
                       match
                         ( str_field "download_url" release,
                           str_field "archive_sha256" release )
                       with
                       | None, None -> J.null
                       | download_url, sha ->
                           J.obj
                             [
                               ("download_url", opt_str_json download_url);
                               ("archive_sha256", opt_str_json sha);
                             ]) );
                 ( "app_manifest",
                   match J.get "app_manifest" release with
                   | Some v -> v
                   | None -> J.null );
                 ("skills", J.arr skills);
                 ( "onboarding_skill_name",
                   opt_str_json (str_field "onboarding_skill_name" release)
                 );
                 ("app_ids", J.arr (List.map J.str app_ids));
                 ("app_templates", J.arr app_templates);
                 ("mcp_servers", J.arr (List.map J.str mcp_servers));
                 ( "scheduled_tasks",
                   match J.get "scheduled_tasks" release with
                   | Some v -> v
                   | None -> J.null );
               ]))

let fetch_remote_plugin_detail_with_download_url_option ~send ~now ~config
    ~auth ~auth_headers ~api_auth_mode _marketplace_name plugin_id
    ~include_download_urls =
  match C.ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_plugin_detail ~send ~config ~auth_headers plugin_id
          ~include_download_urls
      with
      | Error e -> Error e
      | Ok plugin -> (
          (* caller marketplace name is not validated; the backend
             detail response is the source of truth *)
          match (C.scope_of_item plugin, C.canonical_marketplace_name plugin)
          with
          | Some scope, Ok marketplace_name ->
              build_remote_plugin_detail ~send ~now ~config ~auth_headers
                ~api_auth_mode scope marketplace_name plugin_id plugin
          | _, Error e -> Error e
          | None, _ ->
              Error (F.Unexpected_response "remote plugin item missing scope")
          ))

let fetch_remote_plugin_detail ~send ~now ~config ~auth ~auth_headers
    ~api_auth_mode marketplace_name plugin_id =
  fetch_remote_plugin_detail_with_download_url_option ~send ~now ~config
    ~auth ~auth_headers ~api_auth_mode marketplace_name plugin_id
    ~include_download_urls:false

let fetch_remote_plugin_detail_with_download_urls ~send ~now ~config ~auth
    ~auth_headers ~api_auth_mode marketplace_name plugin_id =
  fetch_remote_plugin_detail_with_download_url_option ~send ~now ~config
    ~auth ~auth_headers ~api_auth_mode marketplace_name plugin_id
    ~include_download_urls:true

let fetch_remote_plugin_share_context ~send ~config ~auth ~auth_headers
    plugin_id =
  match C.ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_plugin_detail ~send ~config ~auth_headers plugin_id
          ~include_download_urls:false
      with
      | Error e -> Error e
      | Ok plugin -> C.remote_plugin_share_context plugin)

let remote_plugin_skill_detail_url config ~plugin_id ~skill_name =
  (* path segments pushed (percent-encoded) onto the base path;
     a cannot-be-a-base URL is InvalidBaseUrlPath *)
  match F.url_origin config.F.chatgpt_base_url with
  | None -> Error (F.Invalid_base_url "relative URL without a base")
  | Some (scheme, _) when scheme <> "http" && scheme <> "https" ->
      Error F.Invalid_base_url_path
  | Some _ ->
      Ok
        (F.build_url config.F.chatgpt_base_url
           ("/ps/plugins/" ^ U.percent_encode plugin_id ^ "/skills/"
           ^ U.percent_encode skill_name)
           [])

let fetch_remote_plugin_skill_detail ~send ~config ~auth ~auth_headers
    marketplace_name plugin_id skill_name =
  match C.ensure_auth auth with
  | Error e -> Error e
  | Ok () ->
      if F.scope_of_marketplace_name marketplace_name = None then
        Error (F.Unknown_marketplace marketplace_name)
      else
        match remote_plugin_skill_detail_url config ~plugin_id ~skill_name with
        | Error e -> Error e
        | Ok url -> (
            match
              F.send_and_decode ~send ~config ~auth_headers ~meth:"GET"
                ~url ~body:None
            with
            | Error e -> Error e
            | Ok json -> (
                match (str_field "plugin_id" json, str_field "name" json) with
                | Some response_plugin_id, Some name ->
                    if response_plugin_id <> plugin_id then
                      Error
                        (F.Unexpected_plugin_id
                           {
                             expected = plugin_id;
                             actual = response_plugin_id;
                           })
                    else if name <> skill_name then
                      Error
                        (F.Unexpected_skill_name
                           { expected = skill_name; actual = name })
                    else
                      Ok
                        (J.obj
                           [
                             ( "contents",
                               opt_str_json
                                 (str_field "skill_md_contents" json) );
                           ])
                | _ ->
                    Error
                      (F.Decode_failed
                         { url; source = "invalid skill detail response" })))

let fetch_recommended_plugin_install_metadata ~send ~config ~auth
    ~auth_headers ~api_auth_mode plugin_id =
  match C.ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_plugin_detail_with_timeout ~send ~config ~auth_headers
          plugin_id ~include_download_urls:false
          ~timeout_secs:C.recommended_plugins_timeout_secs
      with
      | Error (F.Unexpected_status { status = 404; _ }) -> Ok None
      | Error e -> Error e
      | Ok plugin ->
          let actual = Option.value (str_field "id" plugin) ~default:"" in
          if actual <> plugin_id then
            Error
              (F.Unexpected_plugin_id { expected = plugin_id; actual })
          else if
            Option.value (str_field "status" plugin) ~default:"AVAILABLE"
            <> "AVAILABLE"
            || str_field "installation_policy" plugin <> Some "AVAILABLE"
          then Ok None
          else
            let app_connector_ids, _ =
              effective_remote_plugin_apps_and_mcp_servers
                (release_of plugin) ~api_auth_mode
            in
            Ok (Some app_connector_ids))

(* ---------- install / uninstall mutations ---------- *)

let mutation_of_json = F.mutation_of_json

let install_remote_plugin_inner ~send ~config ~auth ~auth_headers
    _marketplace_name plugin_id install_attempt_id =
  match C.ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match F.valid_base_url config with
      | Error e -> Error e
      | Ok () ->
          let url =
            F.build_url config.F.chatgpt_base_url
              ("/ps/plugins/" ^ plugin_id ^ "/install")
              [ ("includeAppsNeedingAuth", "true") ]
          in
          let body =
            Option.map
              (fun id ->
                J.to_string (J.obj [ ("install_attempt_id", J.str id) ]))
              install_attempt_id
          in
          (match
             F.send_and_decode ~send ~config ~auth_headers ~meth:"POST"
               ~url ~body
           with
           | Error e -> Error e
           | Ok json -> (
               match mutation_of_json url json with
               | Error e -> Error e
               | Ok response ->
                   if response.F.mutation_id <> plugin_id then
                     Error
                       (F.Unexpected_plugin_id
                          {
                            expected = plugin_id;
                            actual = response.F.mutation_id;
                          })
                   else if not response.F.mutation_enabled then
                     Error
                       (F.Unexpected_enabled_state
                          {
                            plugin_id;
                            expected_enabled = true;
                            actual_enabled = response.F.mutation_enabled;
                          })
                   else Ok response.F.app_ids_needing_auth)))

let install_remote_plugin ~send ~config ~auth ~auth_headers marketplace_name
    plugin_id =
  install_remote_plugin_inner ~send ~config ~auth ~auth_headers
    marketplace_name plugin_id None

let install_remote_plugin_with_install_attempt_id ~send ~config ~auth
    ~auth_headers marketplace_name plugin_id install_attempt_id =
  install_remote_plugin_inner ~send ~config ~auth ~auth_headers
    marketplace_name plugin_id (Some install_attempt_id)

let resolve_remote_plugin_uninstall_target ~send ~config ~auth ~auth_headers
    remote_plugin_id =
  match C.ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_plugin_detail ~send ~config ~auth_headers remote_plugin_id
          ~include_download_urls:false
      with
      | Error e -> Error e
      | Ok plugin -> (
          match C.local_plugin_id plugin with
          | Error e -> Error e
          | Ok plugin_id ->
              let release = release_of plugin in
              let app_declarations =
                match J.get "app_manifest" release with
                | Some manifest ->
                    plugin_app_declarations_from_value manifest
                | None ->
                    app_declarations_from_remote_app_ids
                      (string_list_field "app_ids" release)
              in
              let mcp_server_names =
                List.sort_uniq String.compare
                  (List.filter_map (fun s -> str_field "key" s)
                     (list_field "mcp_servers" release))
              in
              Ok
                (J.obj
                   [
                     ("plugin_id", J.str (C.plugin_id_as_key plugin_id));
                     ( "plugin_name", J.str plugin_id.C.plugin_name );
                     ( "marketplace_name",
                       J.str plugin_id.C.marketplace_name );
                     ( "remote_plugin_id",
                       opt_str_json (str_field "id" plugin) );
                     ( "fallback_capability_summary",
                       J.obj
                         [
                           ( "config_name",
                             J.str (C.plugin_id_as_key plugin_id) );
                           ( "display_name",
                             opt_str_json
                               (str_field "display_name" release) );
                           ( "plugin_namespace",
                             J.str plugin_id.C.plugin_name );
                           ( "description",
                             opt_str_json
                               (prompt_safe_plugin_description
                                  (str_field "description" release)) );
                           ( "has_skills",
                             J.bool (list_field "skills" release <> []) );
                           ( "mcp_server_names",
                             J.arr (List.map J.str mcp_server_names) );
                           ( "app_connector_ids",
                             J.arr
                               (List.map J.str
                                  (app_connector_ids_from_declarations
                                     app_declarations)) );
                         ] );
                   ])))

let remove_dir_all path =
  let rec go p =
    if Sys.is_directory p then begin
      Array.iter (fun name -> go (Filename.concat p name)) (Sys.readdir p);
      Unix.rmdir p
    end
    else Sys.remove p
  in
  go path

(* store.rs PluginStore::try_new + plugin_base_root +
   uninstall_remote (detach + cleanup), then the legacy root *)
let remove_remote_plugin_cache codex_home marketplace_name plugin_name
    legacy_plugin_id =
  if not (Filename.is_relative codex_home) || codex_home = "" then
    (* AbsolutePathBuf::from_absolute_path_checked *)
    if codex_home = "" || codex_home.[0] <> '/' then
      Error
        "failed to resolve remote plugin cache root: path is not absolute"
    else
      match C.plugin_id_new plugin_name marketplace_name with
      | Error err ->
          Error
            (Printf.sprintf
               "invalid remote plugin cache id for `%s` in `%s`: %s"
               plugin_name marketplace_name err)
      | Ok plugin_id ->
          let plugin_cache_root =
            Filename.concat
              (Filename.concat
                 (Filename.concat codex_home plugins_cache_dir)
                 plugin_id.C.marketplace_name)
              plugin_id.C.plugin_name
          in
          let remove_result =
            try
              if Sys.file_exists plugin_cache_root then
                if Sys.is_directory plugin_cache_root then
                  remove_dir_all plugin_cache_root
                else Sys.remove plugin_cache_root;
              Ok ()
            with Sys_error msg ->
              Error
                (Printf.sprintf
                   "failed to remove remote plugin cache entry %s: %s"
                   plugin_cache_root msg)
          in
          (match remove_result with
           | Error e -> Error e
           | Ok () ->
               let legacy_root =
                 Filename.concat
                   (Filename.concat
                      (Filename.concat codex_home plugins_cache_dir)
                      marketplace_name)
                   legacy_plugin_id
               in
               if legacy_root <> plugin_cache_root
                  && Sys.file_exists legacy_root
               then
                 try
                   if Sys.is_directory legacy_root then
                     remove_dir_all legacy_root
                   else Sys.remove legacy_root;
                   Ok ()
                 with Sys_error msg ->
                   Error
                     (Printf.sprintf
                        "failed to remove remote plugin cache entry %s: %s"
                        legacy_root msg)
               else Ok ())
  else
    Error "failed to resolve remote plugin cache root: path is not absolute"

let uninstall_remote_plugin ~send ~config ~auth ~auth_headers target
    ~codex_home =
  match C.ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      let plugin_name =
        Option.value (str_field "plugin_name" target) ~default:""
      in
      let marketplace_name =
        Option.value (str_field "marketplace_name" target) ~default:""
      in
      let remote_plugin_id =
        Option.value (str_field "remote_plugin_id" target) ~default:""
      in
      match F.valid_base_url config with
      | Error e -> Error e
      | Ok () ->
          let url =
            F.build_url config.F.chatgpt_base_url
              ("/ps/plugins/" ^ remote_plugin_id ^ "/uninstall")
              []
          in
          (match
             F.send_and_decode ~send ~config ~auth_headers ~meth:"POST"
               ~url ~body:None
           with
           | Error e -> Error e
           | Ok json -> (
               match mutation_of_json url json with
               | Error e -> Error e
               | Ok response ->
                   if response.F.mutation_id <> remote_plugin_id then
                     Error
                       (F.Unexpected_plugin_id
                          {
                            expected = remote_plugin_id;
                            actual = response.F.mutation_id;
                          })
                   else if response.F.mutation_enabled then
                     Error
                       (F.Unexpected_enabled_state
                          {
                            plugin_id = response.F.mutation_id;
                            expected_enabled = false;
                            actual_enabled = response.F.mutation_enabled;
                          })
                   else
                     (* writer.spawn_blocking(remove_remote_plugin_cache) *)
                     (match
                        remove_remote_plugin_cache codex_home
                          marketplace_name plugin_name response.F.mutation_id
                      with
                      | Ok () -> Ok ()
                      | Error message -> Error (F.Cache_remove message)))))

(* ---------- npm_source.rs ---------- *)

let npm_command = "npm"

let run_capture ~cwd argv =
  let stdout_path = Filename.temp_file "occx-npm-out" ".txt" in
  let stderr_path = Filename.temp_file "occx-npm-err" ".txt" in
  let result =
    try
      let out_fd =
        Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
      in
      let err_fd =
        Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
      in
      let pid =
        Unix.create_process_env (List.hd argv) (Array.of_list argv)
          (Unix.environment ()) Unix.stdin out_fd err_fd
      in
      Unix.close out_fd;
      Unix.close err_fd;
      ignore cwd;
      let _, status = Unix.waitpid [] pid in
      let read path =
        let ic = open_in_bin path in
        let s = really_input_string ic (in_channel_length ic) in
        close_in ic;
        s
      in
      Ok (status, read stdout_path, read stderr_path)
    with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)
  in
  (try Sys.remove stdout_path with _ -> ());
  (try Sys.remove stderr_path with _ -> ());
  result

let exit_status_display = function
  | Unix.WEXITED code -> Printf.sprintf "exit status: %d" code
  | Unix.WSIGNALED signal -> Printf.sprintf "signal: %d" signal
  | Unix.WSTOPPED signal -> Printf.sprintf "stopped: %d" signal

let pack_npm_package destination package version registry command =
  let package_spec =
    match version with
    | Some version -> package ^ "@" ^ version
    | None -> package
  in
  let argv =
    [ command; "pack"; "--ignore-scripts"; "--pack-destination"; destination ]
    @ (match registry with Some r -> [ "--registry"; r ] | None -> [])
    @ [ "--"; package_spec ]
  in
  (* current_dir(destination) *)
  let previous = Sys.getcwd () in
  let result =
    try
      Sys.chdir destination;
      let r = run_capture ~cwd:destination argv in
      Sys.chdir previous;
      r
    with exn ->
      (try Sys.chdir previous with _ -> ());
      raise exn
  in
  match result with
  | Error err -> Error (Printf.sprintf "failed to run npm pack: %s" err)
  | Ok (Unix.WEXITED 0, _, _) -> Ok ()
  | Ok (status, stdout, stderr) ->
      Error
        (Printf.sprintf "npm pack failed with status %s\nstdout:\n%s\nstderr:\n%s"
           (exit_status_display status)
           (U.trim (U.utf8_lossy stdout))
           (U.trim (U.utf8_lossy stderr)))

let find_npm_package_archive destination =
  try
    let archives =
      Sys.readdir destination |> Array.to_list
      |> List.filter_map (fun name ->
             let path = Filename.concat destination name in
             let is_file =
               try not (Sys.is_directory path) with _ -> false
             in
             if is_file && Filename.check_suffix name ".tgz" then Some path
             else None)
    in
    if List.length archives <> 1 then
      Error
        (Printf.sprintf
           "npm pack completed with %d package archives; expected exactly \
            one"
           (List.length archives))
    else Ok (List.hd archives)
  with Sys_error msg ->
    Error (Printf.sprintf "failed to read npm pack destination: %s" msg)

let read_npm_package_archive archive_path =
  try
    let size = (Unix.stat archive_path).Unix.st_size in
    if size > npm_plugin_source_max_archive_bytes then
      Error
        (Printf.sprintf
           "npm package archive is %d bytes, exceeding maximum size of %d \
            bytes"
           size npm_plugin_source_max_archive_bytes)
    else
      let ic = open_in_bin archive_path in
      let bytes = really_input_string ic (in_channel_length ic) in
      close_in ic;
      Ok bytes
  with
  | Unix.Unix_error (err, _, _) ->
      Error
        (Printf.sprintf "failed to inspect npm package archive: %s"
           (Unix.error_message err))
  | Sys_error msg ->
      Error (Printf.sprintf "failed to read npm package archive: %s" msg)

let validate_npm_package_metadata plugin_root package =
  let package_json_path = Filename.concat plugin_root "package.json" in
  try
    let ic = open_in_bin package_json_path in
    let contents = really_input_string ic (in_channel_length ic) in
    close_in ic;
    match J.of_string contents with
    | Error _ ->
        Error
          (Printf.sprintf
             "failed to parse npm plugin package metadata %s: invalid JSON"
             package_json_path)
    | Ok json -> (
        match str_field "name" json with
        | None ->
            Error
              (Printf.sprintf
                 "failed to parse npm plugin package metadata %s: missing \
                  field `name`"
                 package_json_path)
        | Some name ->
            if name <> package then
              Error
                (Printf.sprintf
                   "npm plugin package name '%s' does not match requested \
                    package '%s'"
                   name package)
            else Ok ())
  with Sys_error msg ->
    Error
      (Printf.sprintf "failed to read npm plugin package metadata %s: %s"
         package_json_path msg)

let materialize_npm_plugin_source_with_command codex_home package version
    registry command =
  let staging_root =
    Filename.concat codex_home npm_plugin_source_staging_dir
  in
  try
    C.mkdir_p staging_root;
    (* tempfile::Builder prefix marketplace-plugin-source- *)
    let rec make_tempdir attempt =
      let dir =
        Filename.concat staging_root
          (Printf.sprintf "marketplace-plugin-source-%d-%d" (Unix.getpid ())
             attempt)
      in
      try
        Unix.mkdir dir 0o700;
        dir
      with Unix.Unix_error (Unix.EEXIST, _, _) -> make_tempdir (attempt + 1)
    in
    let tempdir = make_tempdir 0 in
    let cleanup () =
      try remove_dir_all tempdir with _ -> ()
    in
    let result =
      match pack_npm_package tempdir package version registry command with
      | Error e -> Error e
      | Ok () -> (
          match find_npm_package_archive tempdir with
          | Error e -> Error e
          | Ok archive_path -> (
              match read_npm_package_archive archive_path with
              | Error e -> Error e
              | Ok archive_bytes -> (
                  match
                    A.unpack_npm_plugin_package archive_bytes tempdir
                  with
                  | Error e -> Error e
                  | Ok plugin_root -> (
                      match
                        validate_npm_package_metadata plugin_root package
                      with
                      | Error e -> Error e
                      | Ok () ->
                          if
                            plugin_root = ""
                            || plugin_root.[0] <> '/'
                          then
                            Error
                              "failed to resolve materialized plugin \
                               source path: path is not absolute"
                          else Ok (plugin_root, tempdir)))))
    in
    (match result with Error _ -> cleanup () | Ok _ -> ());
    result
  with Sys_error msg ->
    Error
      (Printf.sprintf
         "failed to create marketplace plugin source staging directory %s: \
          %s"
         staging_root msg)

let materialize_npm_plugin_source codex_home package version registry =
  materialize_npm_plugin_source_with_command codex_home package version
    registry npm_command
