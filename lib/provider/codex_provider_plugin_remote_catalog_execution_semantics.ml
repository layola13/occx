(* Completeness deepening round 27 (2026-12-25): remote plugin
   catalog execution本体, semantic 1:1 at 52baeae.  Transcribes
   the executing layer rounds 4/14/15 left as root supply over
   supplied state: core-plugins/src/remote.rs catalog half
   (fetch_remote_marketplaces over the five sources incl.
   GlobalInventory directory-optional arm and the SharedWithMe
   private/unlisted split, fetch_and_cache_remote_plugin_catalog
   / global, invalidate_cached_remote_plugin_catalog_scopes,
   fetch_recommended_plugins + install metadata,
   recommended_plugins_mode, has_fresh_cached_remote_plugin_
   catalog, cached_global_remote_discoverable_plugins,
   fetch_openai_curated_remote_collection_marketplace,
   build_remote_marketplace, fetch_remote_installed_plugins
   (+display assets), fetch_cloud_installed_plugin_marketplaces,
   group_remote_installed_plugins_by_marketplaces,
   build_remote_plugin_summary, remote_discoverable_plugin_
   from_directory_item, remote_plugin_share_context,
   remote_installed_plugin_to_cache_entry / installed_plugin_
   metadata, remote_plugin_interface_to_info,
   remote_skill_interface_to_info, display-name sort,
   non_empty_string, normalize_remote_default_prompt(s),
   fetch_directory_plugins_for_scope_with_cache / for_scope /
   with_optional_collection, fetch_shared_workspace_plugins,
   fetch_installed_plugins_for_scope, list/shared page GETs),
   remote/catalog_cache.rs whole (cache key owner gating,
   FNV-1a cache path, load with ForceRefetch / PreferCache /
   PreferFreshCache arms, 256-byte stale-prefix header scan,
   schema-version eviction, write_atomically, remove,
   3h freshness), remote/search.rs whole (queryless error URL,
   Request source URL stripping, installed:false summaries),
   and the plugin-materialization/src/remote.rs items those
   ride on (scope spellings, canonical marketplace name,
   workspace discoverability, local_plugin_id over the real
   PluginId segment rules, install-policy-source protocol
   projection).

   Directory / installed items cross as their wire JSON exactly
   as serde carries them; summaries, marketplaces, discoverable
   and recommended entries leave as JSON with upstream field
   names.  HTTP sends ride the registered seam through
   Codex_plugin_fetch.send_and_decode with the send injectable;
   auth is the ensure_chatgpt_auth outcome (has_auth /
   uses_codex_backend) plus the identity fields the cache key
   reads.  The disk cache is real filesystem work under the
   supplied codex_home.  Copy complete first; literals verbatim.
   Credential header values are applied in-process only and
   never returned.  Overlap registered only: transport, error
   taxonomy and scope constants from Codex_plugin_fetch, root
   supply from Codex_provider_plugin_root_semantics; nothing
   replaced.  ococ overlap unchanged (no ococ plugin-service
   equivalent). *)

module J = Codex_json
module U = Codex_encoding_utilities
module F = Codex_plugin_fetch

let registry_count = 46

let codex_provider_plugin_remote_catalog_execution_registry_count =
  registry_count

(* ---------- constants (verbatim) ---------- *)

let openai_curated_remote_collection_key = "vertical"
let recommended_plugins_timeout_secs = 5.0
let max_recommended_plugins = 50
let max_recommended_plugin_name_len = 64
let max_recommended_plugin_display_name_len = 64
let max_remote_default_prompt_count = 3
let max_remote_default_prompt_len = 128
let invalid_request_error_code = -32600
let remote_plugin_catalog_disk_cache_schema_version = 1
let remote_plugin_catalog_disk_cache_dir = "cache/remote_plugin_catalog"
let remote_plugin_catalog_disk_cache_ttl_secs = 60 * 60 * 3

type scope = F.scope

type auth_context = {
  has_auth : bool;
  uses_codex_backend : bool;
  account_id : string option;
  chatgpt_user_id : string option;
  is_workspace_account : bool;
}

let auth_context_default =
  {
    has_auth = true;
    uses_codex_backend = true;
    account_id = None;
    chatgpt_user_id = None;
    is_workspace_account = false;
  }

let ensure_auth (auth : auth_context) =
  F.ensure_chatgpt_auth ~has_auth:auth.has_auth
    ~uses_codex_backend:auth.uses_codex_backend

(* ---------- JSON helpers ---------- *)

let str_field name j = J.get_string name j
let opt_str_json = function Some s -> J.str s | None -> J.null
let list_field name j = Option.value (J.get_list name j) ~default:[]

let string_list_field name j =
  List.filter_map J.as_string (list_field name j)

let opt_string_list_json = function
  | Some xs -> J.arr (List.map J.str xs)
  | None -> J.null

let release_of item =
  Option.value (J.get "release" item) ~default:(J.obj [])

let interface_of item =
  Option.value (J.get "interface" (release_of item)) ~default:(J.obj [])

(* ---------- PluginId (core-plugin-common/plugin_id.rs) ---------- *)

let validate_plugin_segment segment kind =
  if segment = "" then
    Error (Printf.sprintf "invalid %s: must not be empty" kind)
  else
    let allow_dots = kind = "plugin name" in
    if allow_dots && (segment = "." || segment = "..") then
      Error
        (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
    else if
      allow_dots
      && (U.starts_with ~prefix:"." segment
         || (let n = String.length segment in
             n > 0 && segment.[n - 1] = '.')
         || (let rec contains i =
               i + 1 < String.length segment
               && ((segment.[i] = '.' && segment.[i + 1] = '.')
                  || contains (i + 1))
             in
             contains 0))
    then
      Error
        (Printf.sprintf
           "invalid %s: dots must separate non-empty name segments" kind)
    else if
      not
        (String.for_all
           (fun ch ->
             (ch >= 'a' && ch <= 'z')
             || (ch >= 'A' && ch <= 'Z')
             || (ch >= '0' && ch <= '9')
             || ch = '-' || ch = '_' || (allow_dots && ch = '.'))
           segment)
    then
      let allowed =
        if allow_dots then "ASCII letters, digits, `.`, `_`, and `-`"
        else "ASCII letters, digits, `_`, and `-`"
      in
      Error
        (Printf.sprintf "invalid %s: only %s are allowed" kind allowed)
    else Ok ()

type plugin_id = { plugin_name : string; marketplace_name : string }

let plugin_id_new plugin_name marketplace_name =
  match validate_plugin_segment plugin_name "plugin name" with
  | Error e -> Error e
  | Ok () -> (
      match validate_plugin_segment marketplace_name "marketplace name" with
      | Error e -> Error e
      | Ok () -> Ok { plugin_name; marketplace_name })

let plugin_id_parse plugin_key =
  match String.rindex_opt plugin_key '@' with
  | None ->
      Error
        (Printf.sprintf
           "invalid plugin key `%s`; expected <plugin>@<marketplace>"
           plugin_key)
  | Some at ->
      let plugin_name = String.sub plugin_key 0 at in
      let marketplace_name =
        String.sub plugin_key (at + 1)
          (String.length plugin_key - at - 1)
      in
      if plugin_name = "" || marketplace_name = "" then
        Error
          (Printf.sprintf
             "invalid plugin key `%s`; expected <plugin>@<marketplace>"
             plugin_key)
      else
        match plugin_id_new plugin_name marketplace_name with
        | Ok id -> Ok id
        | Error message ->
            Error (Printf.sprintf "%s in `%s`" message plugin_key)

let plugin_id_as_key id = id.plugin_name ^ "@" ^ id.marketplace_name

let validate_remote_plugin_id plugin_id =
  if F.is_valid_remote_plugin_id plugin_id then Ok ()
  else
    Error
      ( invalid_request_error_code,
        "invalid remote plugin id: only ASCII letters, digits, `_`, `-`, \
         and `~` are allowed" )

(* ---------- directory item projections ---------- *)

let scope_of_item item =
  Option.bind (str_field "scope" item) F.scope_of_api_value

let workspace_plugin_discoverability item =
  match str_field "discoverability" item with
  | Some d -> Ok d
  | None ->
      Error
        (F.Unexpected_response
           (Printf.sprintf
              "workspace plugin `%s` did not include discoverability"
              (Option.value (str_field "id" item) ~default:"")))

let canonical_marketplace_name item =
  match scope_of_item item with
  | Some F.Global_scope -> Ok F.remote_global_marketplace_name
  | Some F.User_scope -> Ok F.remote_created_by_me_marketplace_name
  | Some F.Workspace_scope -> (
      match workspace_plugin_discoverability item with
      | Error e -> Error e
      | Ok "LISTED" -> Ok F.remote_workspace_marketplace_name
      | Ok ("PRIVATE" | "UNLISTED") ->
          Ok F.remote_workspace_shared_with_me_marketplace_name
      | Ok other ->
          Error
            (F.Unexpected_response
               (Printf.sprintf "unknown discoverability `%s`" other)))
  | None ->
      Error (F.Unexpected_response "remote plugin item missing scope")

let local_plugin_id item =
  match canonical_marketplace_name item with
  | Error e -> Error e
  | Ok marketplace_name -> (
      let name = Option.value (str_field "name" item) ~default:"" in
      match plugin_id_new name marketplace_name with
      | Ok id -> Ok id
      | Error err ->
          Error
            (F.Unexpected_response
               (Printf.sprintf
                  "invalid remote plugin config id for `%s` in `%s`: %s"
                  name marketplace_name err)))

(* RemotePluginInstallPolicySource::into_protocol: Unknown -> None *)
let install_policy_source_into_protocol = function
  | Some "WORKSPACE_SETTING" -> Some "WORKSPACE_SETTING"
  | Some "IMPLICIT_CANONICAL_APP" -> Some "IMPLICIT_CANONICAL_APP"
  | _ -> None

let non_empty_string = function
  | Some value ->
      let value = U.trim value in
      if value = "" then None else Some value
  | None -> None

let normalize_remote_default_prompt prompt =
  let prompt = U.trim prompt in
  if prompt = "" || U.utf8_char_count prompt > max_remote_default_prompt_len
  then None
  else Some prompt

let normalize_remote_default_prompts prompts =
  let prompts =
    List.filter_map normalize_remote_default_prompt prompts
    |> List.filteri (fun i _ -> i < max_remote_default_prompt_count)
  in
  match prompts with [] -> None | _ -> Some prompts

let remote_plugin_interface_to_info item =
  let release = release_of item in
  let interface = interface_of item in
  let display_name = non_empty_string (str_field "display_name" release) in
  let default_prompt =
    match J.get_list "default_prompts" interface with
    | Some prompts -> (
        match
          normalize_remote_default_prompts
            (List.filter_map J.as_string prompts)
        with
        | Some _ as some -> some
        | None ->
            Option.bind (str_field "default_prompt" interface)
              normalize_remote_default_prompt
            |> Option.map (fun p -> [ p ]))
    | None ->
        Option.bind (str_field "default_prompt" interface)
          normalize_remote_default_prompt
        |> Option.map (fun p -> [ p ])
  in
  let capabilities = string_list_field "capabilities" interface in
  let screenshot_urls = string_list_field "screenshot_urls" interface in
  let has_fields =
    display_name <> None
    || str_field "short_description" interface <> None
    || str_field "long_description" interface <> None
    || str_field "developer_name" interface <> None
    || str_field "category" interface <> None
    || capabilities <> []
    || str_field "website_url" interface <> None
    || str_field "privacy_policy_url" interface <> None
    || str_field "terms_of_service_url" interface <> None
    || default_prompt <> None
    || str_field "brand_color" interface <> None
    || str_field "composer_icon_url" interface <> None
    || str_field "logo_url" interface <> None
    || str_field "logo_url_dark" interface <> None
    || screenshot_urls <> []
  in
  if not has_fields then None
  else
    Some
      (J.obj
         [
           ("display_name", opt_str_json display_name);
           ( "short_description",
             opt_str_json (str_field "short_description" interface) );
           ( "long_description",
             opt_str_json (str_field "long_description" interface) );
           ( "developer_name",
             opt_str_json (str_field "developer_name" interface) );
           ("category", opt_str_json (str_field "category" interface));
           ("capabilities", J.arr (List.map J.str capabilities));
           ("website_url", opt_str_json (str_field "website_url" interface));
           ( "privacy_policy_url",
             opt_str_json (str_field "privacy_policy_url" interface) );
           ( "terms_of_service_url",
             opt_str_json (str_field "terms_of_service_url" interface) );
           ("default_prompt", opt_string_list_json default_prompt);
           ("brand_color", opt_str_json (str_field "brand_color" interface));
           ("composer_icon", J.null);
           ( "composer_icon_url",
             opt_str_json (str_field "composer_icon_url" interface) );
           ("logo", J.null);
           ("logo_dark", J.null);
           ("logo_url", opt_str_json (str_field "logo_url" interface));
           ( "logo_url_dark",
             opt_str_json (str_field "logo_url_dark" interface) );
           ("screenshots", J.arr []);
           ("screenshot_urls", J.arr (List.map J.str screenshot_urls));
         ])

let remote_skill_interface_to_info interface =
  match interface with
  | None -> None
  | Some interface ->
      let has_fields =
        str_field "display_name" interface <> None
        || str_field "short_description" interface <> None
        || str_field "icon_small_url" interface <> None
        || str_field "icon_large_url" interface <> None
        || str_field "brand_color" interface <> None
        || str_field "default_prompt" interface <> None
      in
      if not has_fields then None
      else
        Some
          (J.obj
             [
               ( "display_name",
                 opt_str_json (str_field "display_name" interface) );
               ( "short_description",
                 opt_str_json (str_field "short_description" interface) );
               ("icon_small", J.null);
               ("icon_large", J.null);
               ( "icon_small_url",
                 opt_str_json (str_field "icon_small_url" interface) );
               ( "icon_large_url",
                 opt_str_json (str_field "icon_large_url" interface) );
               ( "brand_color",
                 opt_str_json (str_field "brand_color" interface) );
               ( "default_prompt",
                 opt_str_json (str_field "default_prompt" interface) );
             ])

let remote_plugin_share_context item =
  match scope_of_item item with
  | Some (F.Global_scope | F.User_scope) -> Ok None
  | Some F.Workspace_scope -> (
      match workspace_plugin_discoverability item with
      | Error e -> Error e
      | Ok discoverability ->
          let principals =
            match J.get_list "share_principals" item with
            | None -> J.null
            | Some xs ->
                J.arr
                  (List.map
                     (fun p ->
                       J.obj
                         [
                           ( "principal_type",
                             opt_str_json (str_field "principal_type" p) );
                           ( "principal_id",
                             opt_str_json (str_field "principal_id" p) );
                           ("role", opt_str_json (str_field "role" p));
                           ("name", opt_str_json (str_field "name" p));
                         ])
                     xs)
          in
          Ok
            (Some
               (J.obj
                  [
                    ( "remote_plugin_id",
                      opt_str_json (str_field "id" item) );
                    ( "remote_version",
                      opt_str_json
                        (str_field "version" (release_of item)) );
                    ("discoverability", J.str discoverability);
                    ("share_url", opt_str_json (str_field "share_url" item));
                    ( "creator_account_user_id",
                      opt_str_json
                        (str_field "creator_account_user_id" item) );
                    ( "creator_name",
                      opt_str_json (str_field "creator_name" item) );
                    ("share_principals", principals);
                    ( "can_publish_to_workspace",
                      match J.get_bool "can_publish_to_workspace" item with
                      | Some b -> J.bool b
                      | None -> J.null );
                  ])))
  | None ->
      Error (F.Unexpected_response "remote plugin item missing scope")

(* installed item = flattened directory item + installed_at /
   enabled / disabled_skill_names *)
let build_remote_plugin_summary item installed =
  match local_plugin_id item with
  | Error e -> Error e
  | Ok plugin_id -> (
      match remote_plugin_share_context item with
      | Error e -> Error e
      | Ok share_context ->
          let release = release_of item in
          Ok
            (J.obj
               [
                 ("id", J.str (plugin_id_as_key plugin_id));
                 ("remote_plugin_id", opt_str_json (str_field "id" item));
                 ("version", opt_str_json (str_field "version" release));
                 ( "local_version",
                   opt_str_json
                     (Option.bind installed (fun inst ->
                          str_field "version" (release_of inst))) );
                 ("name", opt_str_json (str_field "name" item));
                 ( "share_context",
                   match share_context with
                   | Some c -> c
                   | None -> J.null );
                 ("installed", J.bool (installed <> None));
                 ( "installed_at",
                   opt_str_json
                     (Option.bind installed (fun inst ->
                          str_field "installed_at" inst)) );
                 ( "enabled",
                   J.bool
                     (match installed with
                      | Some inst ->
                          Option.value (J.get_bool "enabled" inst)
                            ~default:false
                      | None -> false) );
                 ( "install_policy",
                   opt_str_json (str_field "installation_policy" item) );
                 ( "install_policy_source",
                   opt_str_json
                     (install_policy_source_into_protocol
                        (str_field "installation_policy_source" item)) );
                 ( "must_show_installation_interstitial",
                   match
                     J.get_bool "must_show_installation_interstitial" item
                   with
                   | Some b -> J.bool b
                   | None -> J.null );
                 ( "auth_policy",
                   opt_str_json (str_field "authentication_policy" item) );
                 ( "availability",
                   J.str
                     (Option.value (str_field "status" item)
                        ~default:"AVAILABLE") );
                 ( "disabled_reason",
                   opt_str_json (str_field "disabled_reason" item) );
                 ( "eligible_plan_types",
                   match J.get_list "eligible_plan_types" item with
                   | Some xs ->
                       J.arr
                         (List.map J.str (List.filter_map J.as_string xs))
                   | None -> J.null );
                 ( "interface",
                   match remote_plugin_interface_to_info item with
                   | Some i -> i
                   | None -> J.null );
                 ( "keywords",
                   J.arr
                     (List.map J.str (string_list_field "keywords" release))
                 );
               ]))

let remote_discoverable_plugin_from_directory_item item =
  match local_plugin_id item with
  | Error e -> Error e
  | Ok plugin_id ->
      let release = release_of item in
      let name = Option.value (str_field "name" item) ~default:"" in
      let display_name =
        Option.value
          (non_empty_string (str_field "display_name" release))
          ~default:name
      in
      let description =
        match
          non_empty_string
            (str_field "short_description" (interface_of item))
        with
        | Some _ as some -> some
        | None -> non_empty_string (str_field "description" release)
      in
      Ok
        (J.obj
           [
             ("config_id", J.str (plugin_id_as_key plugin_id));
             ("remote_plugin_id", opt_str_json (str_field "id" item));
             ("name", J.str display_name);
             ("description", opt_str_json description);
             ( "has_skills",
               J.bool (list_field "skills" release <> []) );
             ( "app_ids",
               J.arr (List.map J.str (string_list_field "app_ids" release))
             );
             ( "install_policy",
               opt_str_json (str_field "installation_policy" item) );
             ( "availability",
               J.str
                 (Option.value (str_field "status" item)
                    ~default:"AVAILABLE") );
           ])

let installed_plugin_metadata id installed =
  let release = release_of installed in
  J.obj
    [
      ("marketplace_name", J.str id.marketplace_name);
      ("id", opt_str_json (str_field "id" installed));
      ("version", opt_str_json (str_field "version" release));
      ("active_bundle", J.null);
      ("name", opt_str_json (str_field "name" installed));
      ( "canonical_app_id",
        opt_str_json (str_field "canonical_app_id" installed) );
      ("installed_at", opt_str_json (str_field "installed_at" installed));
      ( "enabled",
        J.bool
          (Option.value (J.get_bool "enabled" installed) ~default:false) );
      ( "install_policy",
        opt_str_json (str_field "installation_policy" installed) );
      ( "install_policy_source",
        opt_str_json
          (install_policy_source_into_protocol
             (str_field "installation_policy_source" installed)) );
      ( "must_show_installation_interstitial",
        match J.get_bool "must_show_installation_interstitial" installed with
        | Some b -> J.bool b
        | None -> J.null );
      ( "auth_policy",
        opt_str_json (str_field "authentication_policy" installed) );
      ( "availability",
        J.str
          (Option.value (str_field "status" installed) ~default:"AVAILABLE")
      );
      ( "disabled_reason",
        opt_str_json (str_field "disabled_reason" installed) );
      ( "eligible_plan_types",
        match J.get_list "eligible_plan_types" installed with
        | Some xs ->
            J.arr (List.map J.str (List.filter_map J.as_string xs))
        | None -> J.null );
      ( "interface",
        match remote_plugin_interface_to_info installed with
        | Some i -> i
        | None -> J.null );
      ( "keywords",
        J.arr (List.map J.str (string_list_field "keywords" release)) );
    ]

let remote_installed_plugin_to_cache_entry installed =
  match local_plugin_id installed with
  | Error e -> Error e
  | Ok id -> Ok (installed_plugin_metadata id installed)

let remote_plugin_display_name summary =
  match J.get "interface" summary with
  | Some interface -> (
      match str_field "display_name" interface with
      | Some d -> d
      | None -> Option.value (str_field "name" summary) ~default:"")
  | None -> Option.value (str_field "name" summary) ~default:""

let sort_remote_plugin_summaries_by_display_name summaries =
  List.sort
    (fun left right ->
      let l = remote_plugin_display_name left in
      let r = remote_plugin_display_name right in
      let c =
        String.compare (String.lowercase_ascii l)
          (String.lowercase_ascii r)
      in
      if c <> 0 then c
      else
        let c = String.compare l r in
        if c <> 0 then c
        else
          String.compare
            (Option.value (str_field "id" left) ~default:"")
            (Option.value (str_field "id" right) ~default:""))
    summaries

let build_remote_marketplace ~name ~display_name directory_plugins
    installed_plugins ~include_installed_only =
  (* BTreeMap by plugin id: later duplicates replace earlier *)
  let installed_by_id =
    List.fold_left
      (fun acc inst ->
        let id = Option.value (str_field "id" inst) ~default:"" in
        (id, inst) :: List.remove_assoc id acc)
      [] installed_plugins
  in
  let remaining = ref installed_by_id in
  let rec build_directory acc = function
    | [] -> Ok (List.rev acc)
    | plugin :: rest -> (
        let id = Option.value (str_field "id" plugin) ~default:"" in
        let installed = List.assoc_opt id !remaining in
        remaining := List.remove_assoc id !remaining;
        match build_remote_plugin_summary plugin installed with
        | Error e -> Error e
        | Ok summary -> build_directory (summary :: acc) rest)
  in
  match build_directory [] directory_plugins with
  | Error e -> Error e
  | Ok plugins ->
      let extra_result =
        if include_installed_only then
          (* BTreeMap into_values: ascending id order *)
          let sorted =
            List.sort (fun (a, _) (b, _) -> String.compare a b) !remaining
          in
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | (_, inst) :: rest -> (
                match build_remote_plugin_summary inst (Some inst) with
                | Error e -> Error e
                | Ok s -> go (s :: acc) rest)
          in
          go [] sorted
        else Ok []
      in
      (match extra_result with
       | Error e -> Error e
       | Ok extra ->
           let plugins = plugins @ extra in
           if plugins = [] then Ok None
           else
             Ok
               (Some
                  (J.obj
                     [
                       ("name", J.str name);
                       ("display_name", J.str display_name);
                       ("plugins", J.arr plugins);
                     ])))

let group_remote_installed_plugins_by_marketplaces plugins
    visible_marketplaces =
  let by_marketplace = ref [] in
  List.iter
    (fun plugin ->
      let marketplace_name =
        Option.value (str_field "marketplace_name" plugin) ~default:""
      in
      if List.mem marketplace_name visible_marketplaces then
        let name = Option.value (str_field "name" plugin) ~default:"" in
        match plugin_id_new name marketplace_name with
        | Error _ -> ()
        | Ok plugin_id ->
            let summary =
              J.obj
                [
                  ("id", J.str (plugin_id_as_key plugin_id));
                  ("remote_plugin_id", opt_str_json (str_field "id" plugin));
                  ("version", opt_str_json (str_field "version" plugin));
                  ("local_version", J.null);
                  ("name", J.str name);
                  ("share_context", J.null);
                  ("installed", J.bool true);
                  ( "installed_at",
                    opt_str_json (str_field "installed_at" plugin) );
                  ( "enabled",
                    J.bool
                      (Option.value (J.get_bool "enabled" plugin)
                         ~default:false) );
                  ( "install_policy",
                    opt_str_json (str_field "install_policy" plugin) );
                  ( "install_policy_source",
                    opt_str_json (str_field "install_policy_source" plugin)
                  );
                  ( "must_show_installation_interstitial",
                    match
                      J.get_bool "must_show_installation_interstitial" plugin
                    with
                    | Some b -> J.bool b
                    | None -> J.null );
                  ("auth_policy", opt_str_json (str_field "auth_policy" plugin));
                  ( "availability",
                    opt_str_json (str_field "availability" plugin) );
                  ( "disabled_reason",
                    opt_str_json (str_field "disabled_reason" plugin) );
                  ( "eligible_plan_types",
                    match J.get "eligible_plan_types" plugin with
                    | Some v -> v
                    | None -> J.null );
                  ( "interface",
                    match J.get "interface" plugin with
                    | Some v -> v
                    | None -> J.null );
                  ( "keywords",
                    J.arr
                      (List.map J.str (string_list_field "keywords" plugin))
                  );
                ]
            in
            let existing =
              Option.value
                (List.assoc_opt marketplace_name !by_marketplace)
                ~default:[]
            in
            by_marketplace :=
              (marketplace_name, existing @ [ summary ])
              :: List.remove_assoc marketplace_name !by_marketplace)
    plugins;
  List.filter_map
    (fun (marketplace_name, display_name) ->
      match List.assoc_opt marketplace_name !by_marketplace with
      | None -> None
      | Some marketplace_plugins ->
          Some
            (J.obj
               [
                 ("name", J.str marketplace_name);
                 ("display_name", J.str display_name);
                 ( "plugins",
                   J.arr
                     (sort_remote_plugin_summaries_by_display_name
                        marketplace_plugins) );
               ]))
    F.remote_installed_marketplace_display_order

(* ---------- catalog_cache.rs ---------- *)

type cache_mode = Prefer_cache | Prefer_fresh_cache | Force_refetch

type cache_key = {
  chatgpt_base_url : string;
  account_id : string option;
  chatgpt_user_id : string option;
  is_workspace_account : bool;
  scope : scope option;
  collection : string option;
}

let cache_key_new config (auth : auth_context) scope collection =
  let key =
    {
      chatgpt_base_url = config.F.chatgpt_base_url;
      account_id = auth.account_id;
      chatgpt_user_id = auth.chatgpt_user_id;
      is_workspace_account = auth.is_workspace_account;
      scope = (if scope = F.Global_scope then None else Some scope);
      collection;
    }
  in
  if
    scope <> F.Global_scope && key.account_id = None
    && key.chatgpt_user_id = None
  then None
  else Some key

let cache_key_json key =
  (* serde struct order; scope/collection skipped when None *)
  J.obj
    ([
       ("chatgpt_base_url", J.str key.chatgpt_base_url);
       ("account_id", opt_str_json key.account_id);
       ("chatgpt_user_id", opt_str_json key.chatgpt_user_id);
       ("is_workspace_account", J.bool key.is_workspace_account);
     ]
    @ (match key.scope with
       | Some scope -> [ ("scope", J.str (F.scope_api_value scope)) ]
       | None -> [])
    @
    match key.collection with
    | Some c -> [ ("collection", J.str c) ]
    | None -> [])

let cache_path codex_home key =
  let bytes = J.to_string (cache_key_json key) in
  let hash = ref 0xcbf29ce484222325L in
  String.iter
    (fun ch ->
      hash := Int64.logxor !hash (Int64.of_int (Char.code ch));
      hash := Int64.mul !hash 0x100000001b3L)
    bytes;
  Filename.concat
    (Filename.concat codex_home remote_plugin_catalog_disk_cache_dir)
    (Printf.sprintf "%016Lx.json" !hash)

(* RFC3339 <-> epoch seconds (UTC), the chrono DateTime<Utc>
   serde spelling upstream writes *)
let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - (era * 400) in
  let mp = (m + 9) mod 12 in
  let doy = ((153 * mp + 2) / 5) + d - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let civil_from_days z =
  let z = z + 719468 in
  let era = (if z >= 0 then z else z - 146096) / 146097 in
  let doe = z - (era * 146097) in
  let yoe = (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365 in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = ((5 * doy) + 2) / 153 in
  let d = doy - ((153 * mp + 2) / 5) + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  ((if m <= 2 then y + 1 else y), m, d)

let rfc3339_of_epoch epoch =
  let days = epoch / 86400 and secs = epoch mod 86400 in
  let days, secs =
    if secs < 0 then (days - 1, secs + 86400) else (days, secs)
  in
  let y, m, d = civil_from_days days in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" y m d (secs / 3600)
    (secs mod 3600 / 60) (secs mod 60)

let epoch_of_rfc3339 s =
  try
    if String.length s < 20 then None
    else
      let int_at off len = int_of_string (String.sub s off len) in
      let y = int_at 0 4 and m = int_at 5 2 and d = int_at 8 2 in
      let hh = int_at 11 2 and mm = int_at 14 2 and ss = int_at 17 2 in
      if s.[4] <> '-' || s.[7] <> '-' || s.[10] <> 'T' then None
      else
        let base =
          (days_from_civil y m d * 86400) + (hh * 3600) + (mm * 60) + ss
        in
        (* fractional seconds and zone offset *)
        let rest = String.sub s 19 (String.length s - 19) in
        let zone =
          let rec find i =
            if i >= String.length rest then ""
            else if rest.[i] = 'Z' || rest.[i] = '+' || rest.[i] = '-'
            then String.sub rest i (String.length rest - i)
            else find (i + 1)
          in
          find 0
        in
        if zone = "Z" || zone = "" then Some base
        else if String.length zone >= 6 then
          let sign = if zone.[0] = '-' then -1 else 1 in
          let oh = int_of_string (String.sub zone 1 2) in
          let om = int_of_string (String.sub zone 4 2) in
          Some (base - (sign * ((oh * 3600) + (om * 60))))
        else None
  with _ -> None

let is_fresh fetched_at now_epoch =
  match fetched_at with
  | None -> false
  | Some fetched ->
      let age = now_epoch - fetched in
      age >= 0 && age <= remote_plugin_catalog_disk_cache_ttl_secs

(* CatalogHeader::is_stale_prefix over the 256-byte prefix: only
   fully decoded fields count; a non-EOF parse error is not
   stale; metadata must precede plugins with the current schema
   version and a fetched_at present. *)
let catalog_header_is_stale_prefix bytes now_epoch =
  let n = String.length bytes in
  let find_key key =
    let needle = "\"" ^ key ^ "\"" in
    let rec search i =
      if i + String.length needle > n then None
      else if String.sub bytes i (String.length needle) = needle then
        Some i
      else search (i + 1)
    in
    search 0
  in
  (* duplicate known fields are a non-EOF serde error *)
  let count_key key =
    let needle = "\"" ^ key ^ "\"" in
    let rec go i acc =
      if i + String.length needle > n then acc
      else if String.sub bytes i (String.length needle) = needle then
        go (i + String.length needle) (acc + 1)
      else go (i + 1) acc
    in
    go 0 0
  in
  if
    count_key "schema_version" > 1 || count_key "fetched_at" > 1
    || count_key "plugins" > 1
  then false
  else
    match (find_key "schema_version", find_key "fetched_at", find_key "plugins")
    with
    | Some sv_at, Some fa_at, Some plugins_at
      when sv_at < plugins_at && fa_at < plugins_at -> (
        (* extract the two scalar values; truncated values do not
           count as fully decoded *)
        let value_after at =
          let rec skip i =
            if i >= n then None
            else if bytes.[i] = ':' then Some (i + 1)
            else skip (i + 1)
          in
          match skip at with
          | None -> None
          | Some i ->
              let rec skip_ws i =
                if i < n && (bytes.[i] = ' ' || bytes.[i] = '\n'
                            || bytes.[i] = '\t' || bytes.[i] = '\r')
                then skip_ws (i + 1)
                else i
              in
              Some (skip_ws i)
        in
        let schema_version =
          match value_after sv_at with
          | Some i when i < n && bytes.[i] >= '0' && bytes.[i] <= '9' ->
              let rec digits j acc =
                if j < n && bytes.[j] >= '0' && bytes.[j] <= '9' then
                  digits (j + 1) ((acc * 10) + Char.code bytes.[j] - 48)
                else if j < n then Some acc
                else None
              in
              digits i 0
          | _ -> None
        in
        let fetched_at =
          match value_after fa_at with
          | Some i when i < n && bytes.[i] = '"' -> (
              match String.index_from_opt bytes (i + 1) '"' with
              | Some close ->
                  epoch_of_rfc3339
                    (String.sub bytes (i + 1) (close - i - 1))
              | None -> None)
          | _ -> None
        in
        match (schema_version, fetched_at) with
        | Some v, Some fetched
          when v = remote_plugin_catalog_disk_cache_schema_version ->
            not (is_fresh (Some fetched) now_epoch)
        | _ -> false)
    | _ -> false

let read_file_bytes path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let bytes = really_input_string ic len in
  close_in ic;
  bytes

(* read_catalog_bytes: PreferFreshCache reads a 256-byte prefix
   first and may answer None (stale) without the full read *)
let read_catalog_bytes path cache_mode ~now_epoch =
  try
    let ic = open_in_bin path in
    let result =
      if cache_mode = Prefer_fresh_cache then begin
        let prefix_len = 256 in
        let buf = Bytes.create prefix_len in
        let got = input ic buf 0 prefix_len in
        if got < prefix_len then Some (Bytes.sub_string buf 0 got)
        else if
          catalog_header_is_stale_prefix (Bytes.to_string buf) now_epoch
        then None
        else
          let rest =
            let b = Buffer.create 4096 in
            (try
               while true do
                 Buffer.add_string b (input_line ic);
                 Buffer.add_char b '\n'
               done
             with End_of_file -> ());
            Buffer.contents b
          in
          Some (Bytes.to_string buf ^ rest)
      end
      else
        let len = in_channel_length ic in
        Some (really_input_string ic len)
    in
    close_in ic;
    Ok result
  with Sys_error msg -> Error msg

type cached_directory_plugins = {
  plugins : J.t list;
  freshness : [ `Fresh | `Stale ];
}

let load_cached_directory_plugins ~now_epoch codex_home config auth scope
    collection cache_mode =
  if cache_mode = Force_refetch then None
  else
    match cache_key_new config auth scope collection with
    | None -> None
    | Some key -> (
        let path = cache_path codex_home key in
        match read_catalog_bytes path cache_mode ~now_epoch with
        | Error _ -> None
        | Ok None -> None
        | Ok (Some bytes) -> (
            match J.of_string bytes with
            | Error _ ->
                (try Sys.remove path with _ -> ());
                None
            | Ok cache -> (
                match
                  ( J.get_int "schema_version" cache,
                    J.get_list "plugins" cache )
                with
                | Some schema_version, Some plugins ->
                    if
                      schema_version
                      <> remote_plugin_catalog_disk_cache_schema_version
                    then begin
                      (try Sys.remove path with _ -> ());
                      None
                    end
                    else
                      let fetched_at =
                        Option.bind (str_field "fetched_at" cache)
                          epoch_of_rfc3339
                      in
                      if is_fresh fetched_at now_epoch then
                        Some { plugins; freshness = `Fresh }
                      else if cache_mode = Prefer_fresh_cache then None
                      else Some { plugins; freshness = `Stale }
                | _ ->
                    (try Sys.remove path with _ -> ());
                    None)))

let has_cached_directory_plugins ~now_epoch codex_home config auth scope
    cache_mode =
  (* IgnoredAny entries: serde still requires plugins to be an
     array, which load_cached enforces *)
  load_cached_directory_plugins ~now_epoch codex_home config auth scope
    None cache_mode
  <> None

let mkdir_p dir =
  let rec go path =
    if path = "" || path = "." || Sys.file_exists path then ()
    else begin
      go (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go dir

(* codex_utils_path::write_atomically: same-directory temp +
   rename *)
let write_atomically path contents =
  mkdir_p (Filename.dirname path);
  let tmp =
    Printf.sprintf "%s.tmp-%d" path (Unix.getpid ())
  in
  let oc = open_out_bin tmp in
  output_string oc contents;
  close_out oc;
  Unix.rename tmp path

let write_cached_directory_plugins ~now_epoch codex_home config auth scope
    collection plugins =
  match cache_key_new config auth scope collection with
  | None -> ()
  | Some key ->
      let path = cache_path codex_home key in
      let contents =
        J.to_string_pretty
          (J.obj
             [
               ( "schema_version",
                 J.int remote_plugin_catalog_disk_cache_schema_version );
               ("fetched_at", J.str (rfc3339_of_epoch now_epoch));
               ("plugins", J.arr plugins);
             ])
      in
      (try write_atomically path contents with _ -> ())

let remove_cached_directory_plugins codex_home config auth scope collection
    =
  match cache_key_new config auth scope collection with
  | None -> ()
  | Some key ->
      let path = cache_path codex_home key in
      (try Sys.remove path with _ -> ())

let invalidate_cached_remote_plugin_catalog_scopes codex_home config auth
    scopes =
  match ensure_auth auth with
  | Error _ -> ()
  | Ok () ->
      List.iter
        (fun scope ->
          remove_cached_directory_plugins codex_home config auth scope None;
          if scope = F.Global_scope then
            remove_cached_directory_plugins codex_home config auth scope
              (Some openai_curated_remote_collection_key))
        scopes

let has_fresh_cached_remote_plugin_catalog ~now_epoch codex_home config auth
    scope =
  match ensure_auth auth with
  | Error _ -> false
  | Ok () ->
      has_cached_directory_plugins ~now_epoch codex_home config auth scope
        Prefer_fresh_cache

let cached_global_remote_discoverable_plugins ~now_epoch codex_home config
    auth =
  let plugins =
    match
      load_cached_directory_plugins ~now_epoch codex_home config auth
        F.Global_scope None Prefer_cache
    with
    | Some cached -> cached.plugins
    | None -> []
  in
  List.filter_map
    (fun plugin ->
      match remote_discoverable_plugin_from_directory_item plugin with
      | Ok p -> Some p
      | Error _ -> None)
    plugins

(* ---------- page fetches over the send seam ---------- *)

let list_page_of_json url json =
  match (J.get_list "plugins" json, J.get "pagination" json) with
  | Some plugins, Some pagination ->
      Ok (plugins, str_field "next_page_token" pagination)
  | _ ->
      Error
        (F.Decode_failed { url; source = "invalid plugin list response" })

let get_remote_plugin_list_page ~send ~config ~auth_headers scope page_token
    collection =
  match F.valid_base_url config with
  | Error e -> Error e
  | Ok () ->
      let query =
        [
          ("scope", F.scope_api_value scope);
          ("limit", string_of_int F.remote_plugin_list_page_limit);
        ]
        @ (match collection with
           | Some c -> [ ("collection", c) ]
           | None -> [])
        @ (match page_token with
           | Some t -> [ ("pageToken", t) ]
           | None -> [])
      in
      let url = F.build_url config.F.chatgpt_base_url "/ps/plugins/list" query in
      (match
         F.send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
           ~body:None
       with
       | Error e -> Error e
       | Ok json -> list_page_of_json url json)

let get_remote_shared_workspace_plugins_page ~send ~config ~auth_headers
    page_token =
  match F.valid_base_url config with
  | Error e -> Error e
  | Ok () ->
      let query =
        [ ("limit", string_of_int F.remote_plugin_list_page_limit) ]
        @ (match page_token with
           | Some t -> [ ("pageToken", t) ]
           | None -> [])
      in
      let url =
        F.build_url config.F.chatgpt_base_url
          "/ps/plugins/workspace/shared" query
      in
      (match
         F.send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
           ~body:None
       with
       | Error e -> Error e
       | Ok json -> list_page_of_json url json)

let fetch_directory_plugins_for_scope_with_optional_collection ~send ~config
    ~auth_headers scope collection =
  let rec loop page_token acc =
    match
      get_remote_plugin_list_page ~send ~config ~auth_headers scope
        page_token collection
    with
    | Error e -> Error e
    | Ok (plugins, next) -> (
        let acc = acc @ plugins in
        match next with
        | None -> Ok acc
        | Some token -> loop (Some token) acc)
  in
  loop None []

let fetch_directory_plugins_for_scope ~send ~config ~auth_headers scope =
  fetch_directory_plugins_for_scope_with_optional_collection ~send ~config
    ~auth_headers scope None

let fetch_shared_workspace_plugins ~send ~config ~auth_headers =
  let rec loop page_token acc =
    match
      get_remote_shared_workspace_plugins_page ~send ~config ~auth_headers
        page_token
    with
    | Error e -> Error e
    | Ok (plugins, next) -> (
        let acc = acc @ plugins in
        match next with
        | None -> Ok acc
        | Some token -> loop (Some token) acc)
  in
  loop None []

(* installed inventory over raw JSON (complete-inventory,
   cursor-repeat and page-limit ladders as upstream) *)
let fetch_installed_plugins_raw ~send ~now ~config ~auth_headers scope
    ~include_download_urls ~display_assets =
  match F.valid_base_url config with
  | Error e -> Error e
  | Ok () ->
      let deadline =
        now () +. F.remote_installed_plugins_fetch_timeout_secs
      in
      let rec loop pages_left page_token seen acc =
        if now () > deadline then Error F.Installed_plugins_fetch_timeout
        else if pages_left = 0 then
          Error
            (F.Unexpected_response
               "installed plugin inventory pagination exceeded its page \
                limit")
        else
          let query =
            (match scope with
             | F.Single_scope s -> [ ("scope", F.scope_api_value s) ]
             | F.All_scopes -> [])
            @ [ ("limit", string_of_int F.remote_plugin_list_page_limit) ]
            @ (if include_download_urls then
                 [ ("includeDownloadUrls", "true") ]
               else [])
            @ (match display_assets with
               | F.Skip_display_assets ->
                   [ ("includeDisplayAssets", "false") ]
               | F.Include_display_assets -> [])
            @ (match page_token with
               | Some t -> [ ("pageToken", t) ]
               | None -> [])
          in
          let url =
            F.build_url config.F.chatgpt_base_url "/ps/plugins/installed"
              query
          in
          (match
             F.send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
               ~body:None
           with
           | Error e -> Error e
           | Ok json -> (
               match list_page_of_json url json with
               | Error e -> Error e
               | Ok (plugins, next) -> (
                   let acc = acc @ plugins in
                   match next with
                   | None -> Ok acc
                   | Some token ->
                       if List.mem token seen then
                         Error
                           (F.Unexpected_response
                              "installed plugin inventory pagination \
                               repeated a cursor")
                       else
                         loop (pages_left - 1) (Some token)
                           (token :: seen) acc)))
      in
      loop F.max_remote_installed_plugin_pages None [] []

let fetch_installed_plugins_for_scope ~send ~now ~config ~auth_headers scope
    =
  fetch_installed_plugins_raw ~send ~now ~config ~auth_headers
    (F.Single_scope scope) ~include_download_urls:false
    ~display_assets:F.Include_display_assets

type directory_fetch_outcome = {
  plugins : J.t list;
  cache_refresh_needed : bool;
  catalog_cache_used : bool;
}

let directory_fetch_outcome_default =
  { plugins = []; cache_refresh_needed = false; catalog_cache_used = false }

let fetch_directory_plugins_for_scope_with_cache ~send ~now_epoch
    catalog_cache_root ~config ~auth ~auth_headers scope collection
    cache_mode =
  let cached =
    match catalog_cache_root with
    | Some codex_home ->
        load_cached_directory_plugins ~now_epoch codex_home config auth
          scope collection cache_mode
    | None -> None
  in
  match cached with
  | Some cached ->
      Ok
        {
          plugins = cached.plugins;
          cache_refresh_needed = cached.freshness = `Stale;
          catalog_cache_used = true;
        }
  | None -> (
      match
        fetch_directory_plugins_for_scope_with_optional_collection ~send
          ~config ~auth_headers scope collection
      with
      | Error e -> Error e
      | Ok plugins ->
          (match catalog_cache_root with
           | Some codex_home ->
               write_cached_directory_plugins ~now_epoch codex_home config
                 auth scope collection plugins
           | None -> ());
          Ok
            {
              plugins;
              cache_refresh_needed = false;
              catalog_cache_used = false;
            })

let fetch_and_cache_remote_plugin_catalog ~send ~now_epoch codex_home
    ~config ~auth ~auth_headers scope =
  match ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_directory_plugins_for_scope ~send ~config ~auth_headers scope
      with
      | Error e -> Error e
      | Ok plugins ->
          write_cached_directory_plugins ~now_epoch codex_home config auth
            scope None plugins;
          Ok ())

let fetch_and_cache_global_remote_plugin_catalog ~send ~now_epoch codex_home
    ~config ~auth ~auth_headers =
  fetch_and_cache_remote_plugin_catalog ~send ~now_epoch codex_home ~config
    ~auth ~auth_headers F.Global_scope

(* ---------- recommended ---------- *)

let recommended_plugins_mode ~enabled plugins =
  if not enabled then `Legacy
  else
    (* BTreeMap by config_id, first insert wins, into_values is
       ascending config_id order, then take 50 *)
    let by_config_id =
      List.fold_left
        (fun acc (id, name, display_name) ->
          if
            (not (F.is_valid_remote_plugin_id id))
            || U.utf8_char_count name > max_recommended_plugin_name_len
          then acc
          else
            match
              plugin_id_new name F.remote_global_marketplace_name
            with
            | Error _ -> acc
            | Ok plugin_id ->
                let config_id = plugin_id_as_key plugin_id in
                if List.mem_assoc config_id acc then acc
                else
                  let display_name =
                    U.utf8_take_chars
                      max_recommended_plugin_display_name_len
                      (Option.value
                         (non_empty_string (Some display_name))
                         ~default:name)
                  in
                  ( config_id,
                    J.obj
                      [
                        ("config_id", J.str config_id);
                        ("remote_plugin_id", J.str id);
                        ("display_name", J.str display_name);
                      ] )
                  :: acc)
        [] plugins
    in
    let sorted =
      List.sort (fun (a, _) (b, _) -> String.compare a b) by_config_id
      |> List.map snd
      |> List.filteri (fun i _ -> i < max_recommended_plugins)
    in
    `Endpoint sorted

let fetch_recommended_plugins ~send ~config ~auth ~auth_headers =
  match ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match F.valid_base_url config with
      | Error e -> Error e
      | Ok () ->
          let url =
            F.build_url config.F.chatgpt_base_url
              "/ps/plugins/suggested/codex"
              [ ("scope", "GLOBAL"); ("includeInstalled", "false") ]
          in
          (match
             F.send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
               ~body:None
           with
           | Error e -> Error e
           | Ok json -> (
               match (J.get_bool "enabled" json, J.get_list "plugins" json)
               with
               | Some enabled, Some plugins ->
                   let items =
                     List.map
                       (fun p ->
                         match
                           ( str_field "id" p,
                             str_field "name" p,
                             str_field "display_name" p )
                         with
                         | Some id, Some name, Some display_name ->
                             Some (id, name, display_name)
                         | _ -> None)
                       plugins
                   in
                   if List.exists Option.is_none items then
                     Error
                       (F.Decode_failed
                          {
                            url;
                            source = "invalid recommended plugin item";
                          })
                   else
                     Ok
                       (recommended_plugins_mode ~enabled
                          (List.filter_map Fun.id items))
               | _ ->
                   Error
                     (F.Decode_failed
                        {
                          url;
                          source = "invalid recommended plugins response";
                        }))))

(* ---------- installed / cloud / curated ---------- *)

let fetch_remote_installed_plugins_with_display_assets ~send ~now ~config
    ~auth ~auth_headers display_assets =
  match ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_installed_plugins_raw ~send ~now ~config ~auth_headers
          F.All_scopes ~include_download_urls:false ~display_assets
      with
      | Error e -> Error e
      | Ok installed ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | inst :: rest -> (
                match remote_installed_plugin_to_cache_entry inst with
                | Error e -> Error e
                | Ok entry -> go (entry :: acc) rest)
          in
          (match go [] installed with
           | Error e -> Error e
           | Ok entries ->
               Ok
                 (List.sort
                    (fun l r ->
                      let c =
                        String.compare
                          (Option.value (str_field "marketplace_name" l)
                             ~default:"")
                          (Option.value (str_field "marketplace_name" r)
                             ~default:"")
                      in
                      if c <> 0 then c
                      else
                        String.compare
                          (Option.value (str_field "id" l) ~default:"")
                          (Option.value (str_field "id" r) ~default:""))
                    entries)))

let fetch_remote_installed_plugins ~send ~now ~config ~auth ~auth_headers =
  fetch_remote_installed_plugins_with_display_assets ~send ~now ~config
    ~auth ~auth_headers F.Include_display_assets

let fetch_cloud_installed_plugin_marketplaces ~send ~now ~config ~auth
    ~auth_headers =
  match ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_installed_plugins_raw ~send ~now ~config ~auth_headers
          F.All_scopes ~include_download_urls:false
          ~display_assets:F.Skip_display_assets
      with
      | Error e -> Error e
      | Ok installed ->
          let filtered =
            List.filter
              (fun item ->
                Option.value (J.get_bool "enabled" item) ~default:false
                && Option.value (str_field "status" item)
                     ~default:"AVAILABLE"
                   = "AVAILABLE"
                && str_field "disabled_reason" item = None
                && J.get_bool "requires_local_executor" (release_of item)
                   <> Some true
                && F.is_valid_remote_plugin_id
                     (Option.value (str_field "id" item) ~default:""))
              installed
          in
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | inst :: rest -> (
                match remote_installed_plugin_to_cache_entry inst with
                | Error e -> Error e
                | Ok entry -> go (entry :: acc) rest)
          in
          (match go [] filtered with
           | Error e -> Error e
           | Ok plugins ->
               let marketplaces =
                 List.map fst F.remote_installed_marketplace_display_order
               in
               Ok
                 (group_remote_installed_plugins_by_marketplaces plugins
                    marketplaces)))

let fetch_openai_curated_remote_collection_marketplace ~send ~now
    ~now_epoch ~config ~auth ~auth_headers catalog_cache_root cache_mode =
  match ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match
        fetch_directory_plugins_for_scope_with_cache ~send ~now_epoch
          catalog_cache_root ~config ~auth ~auth_headers F.Global_scope
          (Some openai_curated_remote_collection_key) cache_mode
      with
      | Error e -> Error e
      | Ok directory -> (
          match
            fetch_installed_plugins_for_scope ~send ~now ~config
              ~auth_headers F.Global_scope
          with
          | Error e -> Error e
          | Ok installed -> (
              match
                build_remote_marketplace
                  ~name:F.remote_global_marketplace_name
                  ~display_name:F.remote_global_marketplace_display_name
                  directory.plugins installed
                  ~include_installed_only:false
              with
              | Error e -> Error e
              | Ok marketplace ->
                  Ok (marketplace, directory.catalog_cache_used))))

(* ---------- fetch_remote_marketplaces ---------- *)

type marketplace_source =
  | Global
  | Global_inventory of { include_directory : bool }
  | Created_by_me_remote
  | Workspace_directory
  | Shared_with_me

type marketplaces_outcome = {
  marketplaces : J.t list;
  catalog_cache_refresh_scopes : scope list;
  catalog_cache_used : bool;
}

let fetch_remote_marketplaces ~send ~now ~now_epoch ~config ~auth
    ~auth_headers sources catalog_cache_root cache_mode =
  match ensure_auth auth with
  | Error e -> Error e
  | Ok () ->
      let needs_workspace_installed =
        List.exists
          (function Workspace_directory | Shared_with_me -> true | _ -> false)
          sources
      in
      let workspace_installed_result =
        if needs_workspace_installed then
          match
            fetch_installed_plugins_for_scope ~send ~now ~config
              ~auth_headers F.Workspace_scope
          with
          | Error e -> Error e
          | Ok xs -> Ok (Some xs)
        else Ok None
      in
      (match workspace_installed_result with
       | Error e -> Error e
       | Ok workspace_installed ->
           let workspace_installed =
             Option.value workspace_installed ~default:[]
           in
           let marketplaces = ref [] in
           let refresh_scopes = ref [] in
           let cache_used = ref false in
           let push_marketplace = function
             | Some m -> marketplaces := !marketplaces @ [ m ]
             | None -> ()
           in
           let note_directory scope directory =
             if directory.cache_refresh_needed
                && not (List.mem scope !refresh_scopes)
             then refresh_scopes := !refresh_scopes @ [ scope ];
             cache_used := !cache_used || directory.catalog_cache_used
           in
           let scoped_marketplace scope ~include_installed_only =
             match
               fetch_directory_plugins_for_scope_with_cache ~send ~now_epoch
                 catalog_cache_root ~config ~auth ~auth_headers scope None
                 cache_mode
             with
             | Error e -> Error e
             | Ok directory -> (
                 note_directory scope directory;
                 match
                   fetch_installed_plugins_for_scope ~send ~now ~config
                     ~auth_headers scope
                 with
                 | Error e -> Error e
                 | Ok installed -> (
                     match
                       build_remote_marketplace
                         ~name:(F.scope_marketplace_name scope)
                         ~display_name:
                           (F.scope_marketplace_display_name scope)
                         directory.plugins installed ~include_installed_only
                     with
                     | Error e -> Error e
                     | Ok marketplace ->
                         push_marketplace marketplace;
                         Ok ()))
           in
           let global_inventory include_directory =
             let scope = F.Global_scope in
             match
               fetch_installed_plugins_raw ~send ~now ~config ~auth_headers
                 (F.Single_scope scope) ~include_download_urls:false
                 ~display_assets:F.Skip_display_assets
             with
             | Error e -> Error e
             | Ok installed -> (
                 let directory_result =
                   if
                     include_directory
                     || List.exists
                          (fun item ->
                            str_field "version" (release_of item) = None)
                          installed
                   then
                     fetch_directory_plugins_for_scope_with_cache ~send
                       ~now_epoch catalog_cache_root ~config ~auth
                       ~auth_headers scope None cache_mode
                   else Ok directory_fetch_outcome_default
                 in
                 match directory_result with
                 | Error e -> Error e
                 | Ok directory ->
                     note_directory scope directory;
                     (* BTreeMap by remote id; summaries first *)
                     let installed_by_id = ref [] in
                     let build_error = ref None in
                     List.iter
                       (fun item ->
                         if !build_error = None then
                           match
                             build_remote_plugin_summary item (Some item)
                           with
                           | Error e -> build_error := Some e
                           | Ok summary ->
                               let id =
                                 Option.value (str_field "id" item)
                                   ~default:""
                               in
                               installed_by_id :=
                                 (id, summary)
                                 :: List.remove_assoc id !installed_by_id)
                       installed;
                     (match !build_error with
                      | Some e -> Error e
                      | None ->
                          let plugins = ref [] in
                          let dir_error = ref None in
                          List.iter
                            (fun plugin ->
                              if !dir_error = None then
                                let id =
                                  Option.value (str_field "id" plugin)
                                    ~default:""
                                in
                                match
                                  List.assoc_opt id !installed_by_id
                                with
                                | Some summary ->
                                    if
                                      str_field "version" summary = None
                                    then
                                      let version =
                                        str_field "version"
                                          (release_of plugin)
                                      in
                                      let summary =
                                        match summary with
                                        | J.Obj fields ->
                                            J.obj
                                              (List.map
                                                 (fun (k, v) ->
                                                   if k = "version" then
                                                     (k, opt_str_json version)
                                                   else (k, v))
                                                 fields)
                                        | other -> other
                                      in
                                      installed_by_id :=
                                        (id, summary)
                                        :: List.remove_assoc id
                                             !installed_by_id
                                | None ->
                                    if include_directory then
                                      match
                                        build_remote_plugin_summary plugin
                                          None
                                      with
                                      | Error e -> dir_error := Some e
                                      | Ok summary ->
                                          plugins := !plugins @ [ summary ])
                            directory.plugins;
                          (match !dir_error with
                           | Some e -> Error e
                           | None ->
                               let installed_sorted =
                                 List.sort
                                   (fun (a, _) (b, _) ->
                                     String.compare a b)
                                   !installed_by_id
                                 |> List.map snd
                               in
                               let plugins = !plugins @ installed_sorted in
                               if plugins <> [] then
                                 push_marketplace
                                   (Some
                                      (J.obj
                                         [
                                           ( "name",
                                             J.str
                                               (F.scope_marketplace_name
                                                  scope) );
                                           ( "display_name",
                                             J.str
                                               (F.scope_marketplace_display_name
                                                  scope) );
                                           ("plugins", J.arr plugins);
                                         ]));
                               Ok ())))
           in
           let workspace_directory () =
             let scope = F.Workspace_scope in
             match
               fetch_directory_plugins_for_scope_with_cache ~send ~now_epoch
                 catalog_cache_root ~config ~auth ~auth_headers scope None
                 cache_mode
             with
             | Error e -> Error e
             | Ok directory -> (
                 note_directory scope directory;
                 match
                   build_remote_marketplace
                     ~name:(F.scope_marketplace_name scope)
                     ~display_name:(F.scope_marketplace_display_name scope)
                     directory.plugins workspace_installed
                     ~include_installed_only:false
                 with
                 | Error e -> Error e
                 | Ok marketplace ->
                     push_marketplace marketplace;
                     Ok ())
           in
           let shared_with_me () =
             match
               fetch_shared_workspace_plugins ~send ~config ~auth_headers
             with
             | Error e -> Error e
             | Ok shared_plugins -> (
                 let shared_ids =
                   List.map
                     (fun p -> Option.value (str_field "id" p) ~default:"")
                     shared_plugins
                 in
                 let directly_shared =
                   List.fold_left
                     (fun acc plugin ->
                       match acc with
                       | Error _ -> acc
                       | Ok xs -> (
                           match workspace_plugin_discoverability plugin with
                           | Ok ("PRIVATE" | "UNLISTED") -> Ok (xs @ [ plugin ])
                           | Ok _ -> Ok xs
                           | Error e -> Error e))
                     (Ok []) shared_plugins
                 in
                 match directly_shared with
                 | Error e -> Error e
                 | Ok directly_shared -> (
                     match
                       build_remote_marketplace
                         ~name:
                           F.remote_workspace_shared_with_me_private_marketplace_name
                         ~display_name:
                           F.remote_workspace_shared_with_me_private_marketplace_display_name
                         directly_shared workspace_installed
                         ~include_installed_only:false
                     with
                     | Error e -> Error e
                     | Ok marketplace -> (
                         push_marketplace marketplace;
                         let unlisted_installed =
                           List.fold_left
                             (fun acc plugin ->
                               match acc with
                               | Error _ -> acc
                               | Ok xs -> (
                                   match
                                     workspace_plugin_discoverability plugin
                                   with
                                   | Ok "UNLISTED"
                                     when not
                                            (List.mem
                                               (Option.value
                                                  (str_field "id" plugin)
                                                  ~default:"")
                                               shared_ids) ->
                                       Ok (xs @ [ plugin ])
                                   | Ok _ -> Ok xs
                                   | Error e -> Error e))
                             (Ok []) workspace_installed
                         in
                         match unlisted_installed with
                         | Error e -> Error e
                         | Ok unlisted_installed -> (
                             match
                               build_remote_marketplace
                                 ~name:
                                   F.remote_workspace_shared_with_me_unlisted_marketplace_name
                                 ~display_name:
                                   F.remote_workspace_shared_with_me_unlisted_marketplace_display_name
                                 [] unlisted_installed
                                 ~include_installed_only:true
                             with
                             | Error e -> Error e
                             | Ok marketplace ->
                                 push_marketplace marketplace;
                                 Ok ()))))
           in
           let rec run_sources = function
             | [] ->
                 Ok
                   {
                     marketplaces = !marketplaces;
                     catalog_cache_refresh_scopes = !refresh_scopes;
                     catalog_cache_used = !cache_used;
                   }
             | source :: rest -> (
                 let result =
                   match source with
                   | Global ->
                       scoped_marketplace F.Global_scope
                         ~include_installed_only:true
                   | Global_inventory { include_directory } ->
                       global_inventory include_directory
                   | Created_by_me_remote ->
                       scoped_marketplace F.User_scope
                         ~include_installed_only:false
                   | Workspace_directory -> workspace_directory ()
                   | Shared_with_me -> shared_with_me ()
                 in
                 match result with
                 | Error e -> Error e
                 | Ok () -> run_sources rest)
           in
           run_sources sources)

(* ---------- search.rs ---------- *)

type search_request = {
  query : string;
  scope : scope option;
  limit : int;
  page_token : string option;
}

let search_remote_plugins ~send ~config ~auth ~auth_headers search =
  match ensure_auth auth with
  | Error e -> Error e
  | Ok () -> (
      match F.valid_base_url config with
      | Error e -> Error e
      | Ok () ->
          (* queryless endpoint for diagnostics: search terms and
             page tokens never reach errors/telemetry *)
          let url_for_error =
            F.build_url config.F.chatgpt_base_url "/ps/plugins/search" []
          in
          let query =
            [ ("q", search.query) ]
            @ (match search.scope with
               | Some scope -> [ ("scope", F.scope_api_value scope) ]
               | None -> [])
            @ [ ("limit", string_of_int search.limit) ]
            @ (match search.page_token with
               | Some t -> [ ("pageToken", t) ]
               | None -> [])
          in
          let url =
            F.build_url config.F.chatgpt_base_url "/ps/plugins/search" query
          in
          (match
             F.send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
               ~body:None
           with
           | Error (F.Request_failed { source; _ }) ->
               (* source.without_url() + queryless url *)
               Error (F.Request_failed { url = url_for_error; source })
           | Error (F.Unexpected_status { status; body; _ }) ->
               Error
                 (F.Unexpected_status { url = url_for_error; status; body })
           | Error (F.Decode_failed { source; _ }) ->
               Error (F.Decode_failed { url = url_for_error; source })
           | Error e -> Error e
           | Ok json -> (
               match list_page_of_json url_for_error json with
               | Error e -> Error e
               | Ok (plugins, next_page_token) ->
                   let rec go acc = function
                     | [] -> Ok (List.rev acc)
                     | plugin :: rest -> (
                         (* no installed join: installed:false *)
                         match build_remote_plugin_summary plugin None with
                         | Error e -> Error e
                         | Ok summary -> go (summary :: acc) rest)
                   in
                   (match go [] plugins with
                    | Error e -> Error e
                    | Ok summaries -> Ok (summaries, next_page_token)))))
