(* Plugin fetch transport semantics, executable wiring.
   Upstream: plugin-materialization/src/{remote,error_subtype}.rs
   (service config, authenticated request, send_and_decode,
   installed inventory pagination, catalog error taxonomy),
   core-plugins/src/remote.rs (directory/shared/detail/skill/
   recommended/install/uninstall fetches and their validation),
   core-plugins/src/npm_source.rs (npm pack materialization).
   Marketplace/catalog shaping above the fetched items is the
   appserver/tools tracks' surface; this module is the provider
   transport that fetches them.
   Reuse: Codex_transport sqrequest subprocess sends requests
   (ococ engine); auth headers are supplied by the caller's
   Codex_auth/Codex_runtime_auth resolution, exactly as upstream
   resolves credentials per request. No ococ plugin-service
   equivalent exists. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

(* ---------- constants ---------- *)

let remote_global_marketplace_name = "openai-curated-remote"
let remote_created_by_me_marketplace_name = "created-by-me-remote"
let remote_workspace_marketplace_name = "workspace-directory"
let remote_workspace_shared_with_me_marketplace_name =
  "workspace-shared-with-me"

let remote_workspace_shared_with_me_private_marketplace_name =
  "workspace-shared-with-me-private"

let remote_workspace_shared_with_me_unlisted_marketplace_name =
  "workspace-shared-with-me-unlisted"

let remote_global_marketplace_display_name = "OpenAI Curated Remote"
let remote_created_by_me_marketplace_display_name = "Created by me"
let remote_workspace_marketplace_display_name = "Workspace Directory"
let remote_workspace_shared_with_me_private_marketplace_display_name =
  "Shared with me"

let remote_workspace_shared_with_me_unlisted_marketplace_display_name =
  "Shared with me (unlisted)"

let oai_product_sku_header = "OAI-Product-Sku"
let codex_product_sku = "codex"
let remote_plugin_catalog_timeout_secs = 30.0
let remote_installed_plugins_fetch_timeout_secs = 60.0
let max_remote_installed_plugin_pages = 100
let remote_plugin_list_page_limit = 200
let openai_curated_remote_collection_key = "vertical"
let recommended_plugins_timeout_secs = 5.0
let max_recommended_plugins = 50
let max_recommended_plugin_name_len = 64
let max_recommended_plugin_display_name_len = 64
let max_remote_default_prompt_count = 3
let max_remote_default_prompt_len = 128
let invalid_request_error_code = -32600

let remote_installed_marketplace_display_order =
  [
    (remote_global_marketplace_name, remote_global_marketplace_display_name);
    ( remote_created_by_me_marketplace_name,
      remote_created_by_me_marketplace_display_name );
    ( remote_workspace_marketplace_name,
      remote_workspace_marketplace_display_name );
    ( remote_workspace_shared_with_me_marketplace_name,
      remote_workspace_shared_with_me_private_marketplace_display_name );
    ( remote_workspace_shared_with_me_private_marketplace_name,
      remote_workspace_shared_with_me_private_marketplace_display_name );
    ( remote_workspace_shared_with_me_unlisted_marketplace_name,
      remote_workspace_shared_with_me_unlisted_marketplace_display_name );
  ]

(* ---------- scope ---------- *)

type scope = Global_scope | User_scope | Workspace_scope

let scope_api_value = function
  | Global_scope -> "GLOBAL"
  | User_scope -> "USER"
  | Workspace_scope -> "WORKSPACE"

let scope_telemetry_label = function
  | Global_scope -> "marketplace"
  | Workspace_scope -> "workspace"
  | User_scope -> "user"

let scope_marketplace_name = function
  | Global_scope -> remote_global_marketplace_name
  | User_scope -> remote_created_by_me_marketplace_name
  | Workspace_scope -> remote_workspace_marketplace_name

let scope_marketplace_display_name = function
  | Global_scope -> remote_global_marketplace_display_name
  | User_scope -> remote_created_by_me_marketplace_display_name
  | Workspace_scope -> remote_workspace_marketplace_display_name

let scope_of_marketplace_name name =
  if name = remote_global_marketplace_name then Some Global_scope
  else if name = remote_created_by_me_marketplace_name then Some User_scope
  else if
    List.mem name
      [
        remote_workspace_marketplace_name;
        remote_workspace_shared_with_me_marketplace_name;
        remote_workspace_shared_with_me_private_marketplace_name;
        remote_workspace_shared_with_me_unlisted_marketplace_name;
      ]
  then Some Workspace_scope
  else None

let scope_of_api_value = function
  | "GLOBAL" -> Some Global_scope
  | "USER" -> Some User_scope
  | "WORKSPACE" -> Some Workspace_scope
  | _ -> None

type installed_scope = All_scopes | Single_scope of scope

type display_assets = Include_display_assets | Skip_display_assets

(* ---------- error taxonomy ---------- *)

type catalog_error =
  | Auth_required
  | Unsupported_auth_mode
  | Auth_token of string
  | Request_failed of { url : string; source : string }
  | Unexpected_status of { url : string; status : int; body : string }
  | Decode_failed of { url : string; source : string }
  | Invalid_base_url of string
  | Invalid_base_url_path
  | Unknown_marketplace of string
  | Unexpected_plugin_id of { expected : string; actual : string }
  | Unexpected_skill_name of { expected : string; actual : string }
  | Unexpected_enabled_state of {
      plugin_id : string;
      expected_enabled : bool;
      actual_enabled : bool;
    }
  | Invalid_plugin_path of { path : string; reason : string }
  | Plugin_share_checkout_not_available of string
  | Archive_failed of { path : string; source : string }
  | Archive_join_failed of string
  | Archive_too_large of { bytes : int; max_bytes : int }
  | Missing_upload_etag
  | Unexpected_response of string
  | Installed_plugins_fetch_timeout
  | Cache_remove of string

let catalog_error_to_string = function
  | Auth_required -> "chatgpt authentication required for remote plugin catalog"
  | Unsupported_auth_mode ->
      "chatgpt authentication required for remote plugin catalog; api key \
       auth is not supported"
  | Auth_token source ->
      "failed to read auth token for remote plugin catalog: " ^ source
  | Request_failed { url; source } ->
      Printf.sprintf "failed to send remote plugin catalog request to %s: %s"
        url source
  | Unexpected_status { url; status; body } ->
      Printf.sprintf
        "remote plugin catalog request to %s failed with status %s: %s" url
        (U.http_status_display status) body
  | Decode_failed { url; source } ->
      Printf.sprintf "failed to parse remote plugin catalog response from %s: %s"
        url source
  | Invalid_base_url source ->
      "invalid remote plugin catalog base URL: " ^ source
  | Invalid_base_url_path -> "invalid remote plugin catalog base URL path"
  | Unknown_marketplace name ->
      Printf.sprintf "remote marketplace `%s` is not supported" name
  | Unexpected_plugin_id { expected; actual } ->
      Printf.sprintf
        "remote plugin mutation returned unexpected plugin id: expected \
         `%s`, got `%s`"
        expected actual
  | Unexpected_skill_name { expected; actual } ->
      Printf.sprintf
        "remote plugin skill response returned unexpected skill name: \
         expected `%s`, got `%s`"
        expected actual
  | Unexpected_enabled_state { plugin_id; expected_enabled; actual_enabled } ->
      Printf.sprintf
        "remote plugin mutation returned unexpected enabled state for \
         `%s`: expected %b, got %b"
        plugin_id expected_enabled actual_enabled
  | Invalid_plugin_path { path; reason } ->
      Printf.sprintf "invalid plugin path `%s`: %s" path reason
  | Plugin_share_checkout_not_available id ->
      Printf.sprintf
        "remote plugin `%s` is not available for plugin/share/checkout" id
  | Archive_failed { path; source } ->
      Printf.sprintf "failed to archive plugin at `%s`: %s" path source
  | Archive_join_failed source ->
      "failed to join plugin archive task: " ^ source
  | Archive_too_large { bytes; max_bytes } ->
      Printf.sprintf
        "plugin archive would be %d bytes, exceeding the maximum upload \
         size of %d bytes"
        bytes max_bytes
  | Missing_upload_etag ->
      "workspace plugin upload response did not include an etag"
  | Unexpected_response message -> message
  | Installed_plugins_fetch_timeout ->
      "installed plugin inventory fetch exceeded its overall time limit"
  | Cache_remove message -> message

let http_status_sub_error_type status =
  match status with
  | 401 -> "http_401"
  | 403 -> "http_403"
  | 404 -> "http_404"
  | 409 -> "http_409"
  | 429 -> "http_429"
  | s when s >= 500 && s <= 599 -> "http_5xx"
  | _ -> "http_other"

let catalog_error_sub_error_type = function
  | Unexpected_status { status; _ } -> Some (http_status_sub_error_type status)
  | _ -> None

(* ---------- service config + authenticated request ---------- *)

type service_config = {
  chatgpt_base_url : string;
  product_sku : string;
  (* default_headers(): originator + user-agent (+ residency) *)
  default_headers : (string * string) list;
  runtime_auth_configured : bool;
}

let service_config_create ~chatgpt_base_url ~product_sku ~default_headers
    ~runtime_auth_configured =
  {
    chatgpt_base_url;
    product_sku = Option.value product_sku ~default:codex_product_sku;
    default_headers;
    runtime_auth_configured;
  }

let trim_end_slashes s =
  let rec go n =
    if n > 0 && s.[n - 1] = '/' then go (n - 1) else n
  in
  String.sub s 0 (go (String.length s))

let url_origin url =
  match String.index_opt url ':' with
  | None -> None
  | Some colon -> (
      let scheme = String.sub url 0 colon in
      let rest = String.sub url (colon + 1) (String.length url - colon - 1) in
      if not (U.starts_with ~prefix:"//" rest) then None
      else
        let rest = String.sub rest 2 (String.length rest - 2) in
        let authority =
          match String.index_opt rest '/' with
          | Some i -> String.sub rest 0 i
          | None -> rest
        in
        Some (scheme, authority))

(* prepare_authenticated_request destination gate: the actual
   destination is checked before credentials are resolved; the
   request must share the configured service origin, and
   redirects are same-origin only (enforced by the engine
   policy upstream; sqrequest follows its own redirect policy,
   so callers must not hand it cross-origin URLs -- this check
   is the guard). *)
let check_same_origin config url =
  match (url_origin config.chatgpt_base_url, url_origin url) with
  | Some (base_scheme, base_authority), Some (scheme, authority)
    when (base_scheme = "http" || base_scheme = "https")
         && scheme = base_scheme && authority = base_authority ->
      Ok ()
  | _ ->
      Error
        (Auth_token
           "authenticated plugin request must use the configured service \
            origin")

(* ensure_chatgpt_auth *)
let ensure_chatgpt_auth ~has_auth ~uses_codex_backend =
  if not has_auth then Error Auth_required
  else if not uses_codex_backend then Error Unsupported_auth_mode
  else Ok ()

(* with_catalog_request_options: 30s timeout + product SKU
   header on every catalog request. *)
let catalog_headers config auth_headers =
  config.default_headers @ auth_headers
  @ [ (oai_product_sku_header, config.product_sku) ]

type send_result =
  | Responded of { status : int; body : string }
  | Transport_failed of string

let default_send (req : T.http_request) =
  match T.Sqrequest_transport.send req with
  | Ok resp -> Responded { status = resp.status; body = resp.body }
  | Error message -> Transport_failed message

let build_url base path query =
  let base = trim_end_slashes base in
  let url = base ^ path in
  match query with
  | [] -> url
  | pairs -> url ^ "?" ^ U.encode_query pairs

let valid_base_url config =
  match url_origin config.chatgpt_base_url with
  | Some _ -> Ok ()
  | None -> Error (Invalid_base_url "relative URL without a base")

(* send_and_decode *)
let send_and_decode ~send ~config ~auth_headers ~meth ~url ~body =
  match check_same_origin config url with
  | Error err -> Error err
  | Ok () -> (
      let req =
        {
          T.meth;
          url;
          headers =
            catalog_headers config auth_headers
            @ (match body with
               | Some _ -> [ ("content-type", "application/json") ]
               | None -> []);
          body;
        }
      in
      match send req with
      | Transport_failed source -> Error (Request_failed { url; source })
      | Responded { status; body } ->
          if status < 200 || status >= 300 then
            Error (Unexpected_status { url; status; body })
          else
            match J.of_string body with
            | Ok json -> Ok json
            | Error _ ->
                Error
                  (Decode_failed { url; source = "invalid JSON response" }))

(* ---------- directory item (transport-relevant fields) ---------- *)

type directory_item = {
  id : string;
  name : string;
  scope : scope;
  discoverability : string option;
  installation_policy : string;
  authentication_policy : string;
  availability : string;
  release_display_name : string;
  release_description : string;
  raw : J.t;
}

(* Serde-strict field access (round 71): a known field present
   twice is a duplicate-field error, unknown fields are ignored
   (duplicates included), Option fields without #[serde(default)]
   still require the key, and wrong-typed values fail instead of
   being dropped or defaulted.  [None] from any helper fails the
   whole decode, exactly as serde derive. *)
let ( let* ) = Option.bind

let strict_fields known = function
  | J.Obj fields ->
      if
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          known
      then None
      else Some fields
  | _ -> None

let field_value fields name = List.assoc_opt name fields

let req_string fields name =
  match field_value fields name with Some (J.Str s) -> Some s | _ -> None

(* Option<T> without default: key required, null is None. *)
let req_opt_string fields name =
  match field_value fields name with
  | Some J.Null -> Some None
  | Some (J.Str s) -> Some (Some s)
  | _ -> None

(* Option<T> with default: missing or null is None. *)
let opt_string fields name =
  match field_value fields name with
  | None | Some J.Null -> Some None
  | Some (J.Str s) -> Some (Some s)
  | Some _ -> None

let opt_bool fields name =
  match field_value fields name with
  | None | Some J.Null -> Some None
  | Some (J.Bool b) -> Some (Some b)
  | Some _ -> None

let req_bool fields name =
  match field_value fields name with Some (J.Bool b) -> Some b | _ -> None

let req_enum fields name spellings =
  match req_string fields name with
  | Some s when List.mem s spellings -> Some s
  | _ -> None

let opt_enum fields name spellings =
  match opt_string fields name with
  | Some (Some s) when List.mem s spellings -> Some (Some s)
  | Some None -> Some None
  | _ -> None

let string_list_value = function
  | J.Arr xs ->
      if List.for_all (function J.Str _ -> true | _ -> false) xs then
        Some (List.filter_map J.as_string xs)
      else None
  | _ -> None

(* Vec<String> with default: missing is [], null fails. *)
let default_string_list fields name =
  match field_value fields name with
  | None -> Some []
  | Some value -> string_list_value value

(* Option<Vec<String>> with default. *)
let opt_string_list fields name =
  match field_value fields name with
  | None | Some J.Null -> Some None
  | Some value -> Option.map (fun xs -> Some xs) (string_list_value value)

(* Option<Vec<String>> without default: key required. *)
let req_opt_string_list fields name =
  match field_value fields name with
  | Some J.Null -> Some None
  | Some value -> Option.map (fun xs -> Some xs) (string_list_value value)
  | None -> None

let valid_share_principal json =
  let* fields =
    strict_fields [ "principal_type"; "principal_id"; "role"; "name" ] json
  in
  let* _ =
    req_enum fields "principal_type" [ "user"; "group"; "workspace" ]
  in
  let* _ = req_string fields "principal_id" in
  let* _ = req_enum fields "role" [ "reader"; "editor"; "owner" ] in
  let* _ = req_string fields "name" in
  Some ()

let valid_skill_interface json =
  let known =
    [
      "display_name";
      "short_description";
      "brand_color";
      "default_prompt";
      "icon_small_url";
      "icon_large_url";
    ]
  in
  let* fields = strict_fields known json in
  let rec go = function
    | [] -> Some ()
    | name :: rest ->
        let* _ = req_opt_string fields name in
        go rest
  in
  go known

let valid_release_skill json =
  let* fields = strict_fields [ "name"; "description"; "interface" ] json in
  let* _ = req_string fields "name" in
  let* _ = req_string fields "description" in
  match field_value fields "interface" with
  | Some J.Null -> Some ()
  | Some interface -> valid_skill_interface interface
  | None -> None

let valid_app_template json =
  let* fields =
    strict_fields
      [
        "template_id";
        "name";
        "description";
        "category";
        "canonical_connector_id";
        "logo_url";
        "logo_url_dark";
        "materialized_app_ids";
        "reason";
      ]
      json
  in
  let* _ = req_string fields "template_id" in
  let* _ = req_string fields "name" in
  let* _ = opt_string fields "description" in
  let* _ = opt_string fields "category" in
  let* _ = opt_string fields "canonical_connector_id" in
  let* _ = opt_string fields "logo_url" in
  let* _ = opt_string fields "logo_url_dark" in
  let* _ = default_string_list fields "materialized_app_ids" in
  let* _ =
    opt_enum fields "reason"
      [ "NOT_CONFIGURED_FOR_WORKSPACE"; "NO_ACTIVE_WORKSPACE" ]
  in
  Some ()

let valid_mcp_server json =
  let* fields = strict_fields [ "key" ] json in
  let* _ = req_string fields "key" in
  Some ()

let u32_value = function
  | J.Num n ->
      if
        n <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') n
        && (n = "0" || n.[0] <> '0')
      then
        match Int64.of_string_opt n with
        | Some v when v <= 4294967295L -> Some ()
        | _ -> None
      else None
  | _ -> None

let weekday_list_value = function
  | J.Arr xs ->
      if
        List.for_all
          (function
            | J.Str s ->
                List.mem s [ "MO"; "TU"; "WE"; "TH"; "FR"; "SA"; "SU" ]
            | _ -> false)
          xs
      then Some ()
      else None
  | _ -> None

let valid_scheduled_task json =
  let* fields =
    strict_fields [ "key"; "name"; "prompt"; "schedule" ] json
  in
  let* _ = req_string fields "key" in
  let* _ = req_string fields "name" in
  let* _ = req_string fields "prompt" in
  let* schedule = field_value fields "schedule" in
  let* sfields = strict_fields [ "type" ] schedule in
  match req_string sfields "type" with
  | Some "hourly" ->
      let* fields =
        strict_fields [ "type"; "intervalHours"; "days" ] schedule
      in
      let* interval = field_value fields "intervalHours" in
      let* () = u32_value interval in
      (match field_value fields "days" with
       | Some J.Null -> Some ()
       | Some days -> weekday_list_value days
       | None -> None)
  | Some ("daily" | "weekdays") ->
      let* fields = strict_fields [ "type"; "time" ] schedule in
      let* _ = req_string fields "time" in
      Some ()
  | Some "weekly" ->
      let* fields = strict_fields [ "type"; "days"; "time" ] schedule in
      let* days = field_value fields "days" in
      let* () = weekday_list_value days in
      let* _ = req_string fields "time" in
      Some ()
  | _ -> None

let valid_release_interface json =
  let required_options =
    [
      "short_description";
      "long_description";
      "developer_name";
      "category";
      "website_url";
      "privacy_policy_url";
      "terms_of_service_url";
      "brand_color";
      "default_prompt";
      "composer_icon_url";
      "logo_url";
      "logo_url_dark";
    ]
  in
  let* fields =
    strict_fields
      (required_options
      @ [ "capabilities"; "default_prompts"; "screenshot_urls" ])
      json
  in
  let rec go = function
    | [] -> Some ()
    | name :: rest ->
        let* _ = req_opt_string fields name in
        go rest
  in
  let* () = go required_options in
  let* _ = default_string_list fields "capabilities" in
  let* _ = req_opt_string_list fields "default_prompts" in
  let* _ = default_string_list fields "screenshot_urls" in
  Some ()

(* RemotePluginReleaseResponse.  The flattened archive-download
   half keeps upstream's leniency: bundle_size_bytes, the release
   id, signing and bundle_download_error absorb any JSON value;
   only bundle_download_url is a typed Option<String>. *)
let valid_release json =
  let* fields =
    strict_fields
      [
        "version";
        "requires_local_executor";
        "requires_executor";
        "display_name";
        "description";
        "bundle_download_url";
        "app_ids";
        "app_manifest";
        "app_templates";
        "unavailable_app_templates";
        "keywords";
        "interface";
        "skills";
        "onboarding_skill_name";
        "mcp_servers";
        "scheduled_tasks";
      ]
      json
  in
  if
    field_value fields "app_templates" <> None
    && field_value fields "unavailable_app_templates" <> None
  then None
  else
    let* _ = opt_string fields "version" in
    let* _ = opt_bool fields "requires_local_executor" in
    let* _ = opt_bool fields "requires_executor" in
    let* display_name = req_string fields "display_name" in
    let* description = req_string fields "description" in
    let* _ = opt_string fields "bundle_download_url" in
    let* _ = default_string_list fields "app_ids" in
    let* _ =
      match
        ( field_value fields "app_templates",
          field_value fields "unavailable_app_templates" )
      with
      | None, None -> Some ()
      | Some (J.Arr xs), None | None, Some (J.Arr xs) ->
          if List.for_all (fun x -> valid_app_template x <> None) xs then
            Some ()
          else None
      | _ -> None
    in
    let* _ = default_string_list fields "keywords" in
    let* interface = field_value fields "interface" in
    let* () = valid_release_interface interface in
    let* _ =
      match field_value fields "skills" with
      | None -> Some ()
      | Some (J.Arr xs) ->
          if List.for_all (fun x -> valid_release_skill x <> None) xs then
            Some ()
          else None
      | Some _ -> None
    in
    let* _ = opt_string fields "onboarding_skill_name" in
    let* _ =
      match field_value fields "mcp_servers" with
      | None -> Some ()
      | Some (J.Arr xs) ->
          if List.for_all (fun x -> valid_mcp_server x <> None) xs then
            Some ()
          else None
      | Some _ -> None
    in
    let* _ =
      match field_value fields "scheduled_tasks" with
      | Some J.Null -> Some ()
      | Some (J.Arr xs) ->
          if List.for_all (fun x -> valid_scheduled_task x <> None) xs then
            Some ()
          else None
      | _ -> None
    in
    Some (display_name, description)

let directory_item_known_fields =
  [
    "id";
    "name";
    "canonical_app_id";
    "scope";
    "discoverability";
    "creator_account_user_id";
    "creator_name";
    "share_url";
    "share_principals";
    "can_publish_to_workspace";
    "installation_policy";
    "installation_policy_source";
    "must_show_installation_interstitial";
    "authentication_policy";
    "status";
    "disabled_reason";
    "eligible_plan_types";
    "release";
  ]

(* RemotePluginDirectoryItem: installation_policy_source is an
   Option without default (key required; any string is the
   #[serde(other)] Unknown arm), status defaults to AVAILABLE
   with ENABLED as its alias, and disabled_reason absorbs
   unknown snake_case spellings as Unknown. *)
let directory_item_of_fields fields json =
  let* id = req_string fields "id" in
  let* name = req_string fields "name" in
  let* _ = opt_string fields "canonical_app_id" in
  let* scope =
    Option.bind (req_string fields "scope") scope_of_api_value
  in
  let* discoverability =
    opt_enum fields "discoverability" [ "LISTED"; "UNLISTED"; "PRIVATE" ]
  in
  let* _ = opt_string fields "creator_account_user_id" in
  let* _ = opt_string fields "creator_name" in
  let* _ = opt_string fields "share_url" in
  let* _ =
    match field_value fields "share_principals" with
    | None | Some J.Null -> Some ()
    | Some (J.Arr xs) ->
        if List.for_all (fun x -> valid_share_principal x <> None) xs then
          Some ()
        else None
    | Some _ -> None
  in
  let* _ = opt_bool fields "can_publish_to_workspace" in
  let* installation_policy =
    req_enum fields "installation_policy"
      [ "NOT_AVAILABLE"; "AVAILABLE"; "INSTALLED_BY_DEFAULT" ]
  in
  let* _ = req_opt_string fields "installation_policy_source" in
  let* _ = opt_bool fields "must_show_installation_interstitial" in
  let* authentication_policy =
    req_enum fields "authentication_policy" [ "ON_INSTALL"; "ON_USE" ]
  in
  let* availability =
    match field_value fields "status" with
    | None -> Some "AVAILABLE"
    | Some (J.Str ("AVAILABLE" | "ENABLED")) -> Some "AVAILABLE"
    | Some (J.Str "DISABLED_BY_ADMIN") -> Some "DISABLED_BY_ADMIN"
    | Some _ -> None
  in
  let* _ = opt_string fields "disabled_reason" in
  let* _ = opt_string_list fields "eligible_plan_types" in
  let* release = field_value fields "release" in
  let* release_display_name, release_description = valid_release release in
  Some
    {
      id;
      name;
      scope;
      discoverability;
      installation_policy;
      authentication_policy;
      availability;
      release_display_name;
      release_description;
      raw = json;
    }

let directory_item_of_json json =
  let* fields = strict_fields directory_item_known_fields json in
  directory_item_of_fields fields json

let workspace_plugin_discoverability item =
  match item.discoverability with
  | Some d -> Ok d
  | None ->
      Error
        (Unexpected_response
           (Printf.sprintf "workspace plugin `%s` did not include discoverability"
              item.id))

let canonical_marketplace_name item =
  match item.scope with
  | Global_scope -> Ok remote_global_marketplace_name
  | User_scope -> Ok remote_created_by_me_marketplace_name
  | Workspace_scope -> (
      match workspace_plugin_discoverability item with
      | Error err -> Error err
      | Ok "LISTED" -> Ok remote_workspace_marketplace_name
      | Ok ("PRIVATE" | "UNLISTED") ->
          Ok remote_workspace_shared_with_me_marketplace_name
      | Ok other ->
          Error
            (Unexpected_response
               (Printf.sprintf "unknown discoverability `%s`" other)))

let is_valid_remote_plugin_id plugin_id =
  plugin_id <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || c = '-' || c = '_' || c = '~')
       plugin_id

let validate_remote_plugin_id plugin_id =
  if is_valid_remote_plugin_id plugin_id then Ok ()
  else
    Error
      ( invalid_request_error_code,
        "invalid remote plugin id: only ASCII letters, digits, `_`, `-`, \
         and `~` are allowed" )

(* ---------- paginated fetches ---------- *)

(* RemotePluginListResponse / RemotePluginPagination:
   next_page_token is an Option without default. *)
let pagination_next_token json =
  let* fields = strict_fields [ "next_page_token" ] json in
  req_opt_string fields "next_page_token"

let list_page_items json =
  let* fields = strict_fields [ "plugins"; "pagination" ] json in
  let* plugins =
    match field_value fields "plugins" with
    | Some (J.Arr xs) -> Some xs
    | _ -> None
  in
  let* pagination = field_value fields "pagination" in
  let* next = pagination_next_token pagination in
  let items = List.map directory_item_of_json plugins in
  if List.for_all Option.is_some items then
    Some (List.filter_map Fun.id items, next)
  else None

(* fetch_directory_plugins_for_scope_with_optional_collection:
   GET ps/plugins/list?scope&limit=200[&collection][&pageToken],
   following next_page_token to exhaustion. *)
let fetch_directory_plugins ~send ~config ~auth_headers ~scope ~collection =
  match valid_base_url config with
  | Error err -> Error err
  | Ok () ->
      let rec loop page_token acc =
        let query =
          [
            ("scope", scope_api_value scope);
            ("limit", string_of_int remote_plugin_list_page_limit);
          ]
          @ (match collection with
             | Some c -> [ ("collection", c) ]
             | None -> [])
          @ (match page_token with
             | Some t -> [ ("pageToken", t) ]
             | None -> [])
        in
        let url = build_url config.chatgpt_base_url "/ps/plugins/list" query in
        match
          send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
            ~body:None
        with
        | Error err -> Error err
        | Ok json -> (
            match list_page_items json with
            | None ->
                Error
                  (Decode_failed
                     { url; source = "invalid plugin list response" })
            | Some (items, next) -> (
                let acc = acc @ items in
                match next with
                | None -> Ok acc
                | Some token -> loop (Some token) acc))
      in
      loop None []

(* fetch_shared_workspace_plugins: GET ps/plugins/workspace/shared *)
let fetch_shared_workspace_plugins ~send ~config ~auth_headers =
  match valid_base_url config with
  | Error err -> Error err
  | Ok () ->
      let rec loop page_token acc =
        let query =
          [ ("limit", string_of_int remote_plugin_list_page_limit) ]
          @ (match page_token with
             | Some t -> [ ("pageToken", t) ]
             | None -> [])
        in
        let url =
          build_url config.chatgpt_base_url "/ps/plugins/workspace/shared"
            query
        in
        match
          send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
            ~body:None
        with
        | Error err -> Error err
        | Ok json -> (
            match list_page_items json with
            | None ->
                Error
                  (Decode_failed
                     { url; source = "invalid plugin list response" })
            | Some (items, next) -> (
                let acc = acc @ items in
                match next with
                | None -> Ok acc
                | Some token -> loop (Some token) acc))
      in
      loop None []

type installed_item = {
  plugin : directory_item;
  installed_at : string option;
  enabled : bool;
  disabled_skill_names : string list;
}

(* RemotePluginInstalledItem: the directory item is flattened,
   installed_at is a defaulted Option<DateTime<Utc>>, enabled is
   required, disabled_skill_names defaults to []. *)
let installed_item_of_json json =
  let* fields =
    strict_fields
      (directory_item_known_fields
      @ [ "installed_at"; "enabled"; "disabled_skill_names" ])
      json
  in
  let* plugin = directory_item_of_fields fields json in
  let* installed_at = opt_string fields "installed_at" in
  let* () =
    match installed_at with
    | None -> Some ()
    | Some ts ->
        if U.epoch_of_rfc3339 ts <> None then Some () else None
  in
  let* enabled = req_bool fields "enabled" in
  let* disabled_skill_names =
    default_string_list fields "disabled_skill_names"
  in
  Some { plugin; installed_at; enabled; disabled_skill_names }

let installed_page_items json =
  let* fields = strict_fields [ "plugins"; "pagination" ] json in
  let* plugins =
    match field_value fields "plugins" with
    | Some (J.Arr xs) -> Some xs
    | _ -> None
  in
  let* pagination = field_value fields "pagination" in
  let* next = pagination_next_token pagination in
  let items = List.map installed_item_of_json plugins in
  if List.for_all Option.is_some items then
    Some (List.filter_map Fun.id items, next)
  else None

(* fetch_installed_plugins: only a complete inventory is
   authoritative -- every failure discards all fetched pages.
   Cursor repeats and page-limit overflow are errors; the whole
   fetch is bounded by the 60s overall timeout (deadline passed
   in as [now]/[deadline]). *)
let fetch_installed_plugins ~send ~now ~config ~auth_headers ~scope
    ~include_download_urls ~display_assets =
  match valid_base_url config with
  | Error err -> Error err
  | Ok () ->
      let deadline = now () +. remote_installed_plugins_fetch_timeout_secs in
      let rec loop pages_left page_token seen acc =
        if now () > deadline then Error Installed_plugins_fetch_timeout
        else if pages_left = 0 then
          Error
            (Unexpected_response
               "installed plugin inventory pagination exceeded its page \
                limit")
        else
          let query =
            (match scope with
             | Single_scope scope -> [ ("scope", scope_api_value scope) ]
             | All_scopes -> [])
            @ [ ("limit", string_of_int remote_plugin_list_page_limit) ]
            @ (if include_download_urls then
                 [ ("includeDownloadUrls", "true") ]
               else [])
            @ (match display_assets with
               | Skip_display_assets -> [ ("includeDisplayAssets", "false") ]
               | Include_display_assets -> [])
            @ (match page_token with
               | Some t -> [ ("pageToken", t) ]
               | None -> [])
          in
          let url =
            build_url config.chatgpt_base_url "/ps/plugins/installed" query
          in
          match
            send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
              ~body:None
          with
          | Error err -> Error err
          | Ok json -> (
              match installed_page_items json with
              | Some (items, next) ->
                  let acc = acc @ items in
                  (match next with
                   | None -> Ok acc
                   | Some token ->
                         if List.mem token seen then
                           Error
                             (Unexpected_response
                                "installed plugin inventory pagination \
                                 repeated a cursor")
                       else
                         loop (pages_left - 1) (Some token) (token :: seen)
                           acc)
              | None ->
                  Error
                    (Decode_failed
                       { url; source = "invalid installed plugins response" }))
      in
      loop max_remote_installed_plugin_pages None [] []

(* fetch_plugin_detail: GET ps/plugins/{id}[?includeDownloadUrls=true] *)
let fetch_plugin_detail ~send ~config ~auth_headers ~plugin_id
    ~include_download_urls =
  match valid_base_url config with
  | Error err -> Error err
  | Ok () ->
      let query =
        if include_download_urls then [ ("includeDownloadUrls", "true") ]
        else []
      in
      let url =
        build_url config.chatgpt_base_url
          ("/ps/plugins/" ^ plugin_id)
          query
      in
      (match
         send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
           ~body:None
       with
       | Error err -> Error err
       | Ok json -> (
           match directory_item_of_json json with
           | Some item -> Ok item
           | None ->
               Error
                 (Decode_failed
                    { url; source = "invalid plugin detail response" })))

(* remote_plugin_skill_detail_url: path segments are pushed
   (percent-encoded) onto the base path. *)
let skill_detail_url config ~plugin_id ~skill_name =
  match url_origin config.chatgpt_base_url with
  | None -> Error (Invalid_base_url "relative URL without a base")
  | Some _ ->
      Ok
        (build_url config.chatgpt_base_url
           ("/ps/plugins/" ^ U.percent_encode plugin_id ^ "/skills/"
           ^ U.percent_encode skill_name)
           [])

type skill_detail = {
  skill_plugin_id : string;
  skill_name : string;
  skill_md_contents : string option;
}

(* RemotePluginSkillDetailResponse: skill_md_contents is an
   Option without default. *)
let skill_detail_of_json json =
  let* fields =
    strict_fields [ "plugin_id"; "name"; "skill_md_contents" ] json
  in
  let* skill_plugin_id = req_string fields "plugin_id" in
  let* skill_name = req_string fields "name" in
  let* skill_md_contents = req_opt_string fields "skill_md_contents" in
  Some { skill_plugin_id; skill_name; skill_md_contents }

let fetch_plugin_skill_detail ~send ~config ~auth_headers ~plugin_id
    ~skill_name =
  match skill_detail_url config ~plugin_id ~skill_name with
  | Error err -> Error err
  | Ok url -> (
      match
        send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
          ~body:None
      with
      | Error err -> Error err
      | Ok json -> (
          match skill_detail_of_json json with
          | Some detail ->
              if detail.skill_plugin_id <> plugin_id then
                Error
                  (Unexpected_plugin_id
                     {
                       expected = plugin_id;
                       actual = detail.skill_plugin_id;
                     })
              else if detail.skill_name <> skill_name then
                Error
                  (Unexpected_skill_name
                     { expected = skill_name; actual = detail.skill_name })
              else Ok detail
          | None ->
              Error
                (Decode_failed
                   { url; source = "invalid skill detail response" })))

(* ---------- recommended ---------- *)

type recommended_plugin = {
  config_id : string;
  remote_plugin_id : string;
  display_name : string;
}

type recommended_mode =
  | Recommended_legacy
  | Recommended_endpoint of recommended_plugin list

let non_empty_string = function
  | Some s ->
      let s = U.trim s in
      if s = "" then None else Some s
  | None -> None

(* normalize_remote_default_prompts *)
let normalize_remote_default_prompt prompt =
  let prompt = U.trim prompt in
  if prompt = "" || U.utf8_char_count prompt > max_remote_default_prompt_len
  then None
  else Some prompt

let normalize_remote_default_prompts prompts =
  let normalized =
    List.filter_map normalize_remote_default_prompt prompts
    |> List.filteri (fun i _ -> i < max_remote_default_prompt_count)
  in
  match normalized with [] -> None | _ -> Some normalized

(* recommended_plugins_mode: disabled endpoint is Legacy;
   invalid ids and overlong names are skipped; display name
   falls back to name and truncates to 64 chars; dedupe by
   config id keeping the first; cap 50. PluginId validity is
   approximated by a nonempty name without '@' (the config-id
   separator) -- full PluginId rules live in the plugin track. *)
let valid_plugin_name_segment name =
  name <> "" && name <> "." && name <> ".."
  && not (U.starts_with ~prefix:"." name)
  && name.[String.length name - 1] <> '.'
  && (let rec contains i =
        i + 1 < String.length name
        && ((name.[i] = '.' && name.[i + 1] = '.') || contains (i + 1))
      in
      not (contains 0))
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || c = '-' || c = '_' || c = '.')
       name

let recommended_plugins_mode ~enabled plugins =
  if not enabled then Recommended_legacy
  else
    (* BTreeMap by config_id: first insert wins, into_values is
       ascending config_id order, then take 50 *)
    let by_config_id =
      List.fold_left
        (fun acc (id, name, display_name) ->
          if
            (not (is_valid_remote_plugin_id id))
            || U.utf8_char_count name > max_recommended_plugin_name_len
            || not (valid_plugin_name_segment name)
          then acc
          else
            let config_id = name ^ "@" ^ remote_global_marketplace_name in
            if List.mem_assoc config_id acc then acc
            else
              let display_name =
                U.utf8_take_chars max_recommended_plugin_display_name_len
                  (Option.value (non_empty_string (Some display_name))
                     ~default:name)
              in
              ( config_id,
                { config_id; remote_plugin_id = id; display_name } )
              :: acc)
        [] plugins
    in
    Recommended_endpoint
      (List.sort (fun (a, _) (b, _) -> String.compare a b) by_config_id
       |> List.map snd
       |> List.filteri (fun i _ -> i < max_recommended_plugins))

(* RecommendedPluginsResponse / RecommendedPluginItem. *)
let recommended_response_of_json json =
  let* fields = strict_fields [ "enabled"; "plugins" ] json in
  let* enabled = req_bool fields "enabled" in
  let* plugins =
    match field_value fields "plugins" with
    | Some (J.Arr xs) -> Some xs
    | _ -> None
  in
  let items =
    List.map
      (fun item ->
        let* fields =
          strict_fields [ "id"; "name"; "display_name" ] item
        in
        let* id = req_string fields "id" in
        let* name = req_string fields "name" in
        let* display_name = req_string fields "display_name" in
        Some (id, name, display_name))
      plugins
  in
  if List.for_all Option.is_some items then
    Some (enabled, List.filter_map Fun.id items)
  else None

let fetch_recommended_plugins ~send ~config ~auth_headers =
  match valid_base_url config with
  | Error err -> Error err
  | Ok () ->
      let url =
        build_url config.chatgpt_base_url "/ps/plugins/suggested/codex"
          [ ("scope", "GLOBAL"); ("includeInstalled", "false") ]
      in
      (match
         send_and_decode ~send ~config ~auth_headers ~meth:"GET" ~url
           ~body:None
       with
       | Error err -> Error err
       | Ok json -> (
           match recommended_response_of_json json with
           | Some (enabled, items) ->
               Ok (recommended_plugins_mode ~enabled items)
           | None ->
               Error
                 (Decode_failed
                    { url; source = "invalid recommended plugins response" })))

(* ---------- install / uninstall mutations ---------- *)

type mutation_response = {
  mutation_id : string;
  mutation_enabled : bool;
  app_ids_needing_auth : string list option;
}

(* RemotePluginMutationResponse: app_ids_needing_auth is an
   Option without default; non-string elements fail. *)
let mutation_of_json url json =
  let decoded =
    let* fields =
      strict_fields [ "id"; "enabled"; "app_ids_needing_auth" ] json
    in
    let* mutation_id = req_string fields "id" in
    let* mutation_enabled = req_bool fields "enabled" in
    let* app_ids_needing_auth =
      req_opt_string_list fields "app_ids_needing_auth"
    in
    Some { mutation_id; mutation_enabled; app_ids_needing_auth }
  in
  match decoded with
  | Some response -> Ok response
  | None ->
      Error
        (Decode_failed { url; source = "invalid plugin mutation response" })

(* install_remote_plugin: POST ps/plugins/{id}/install?
   includeAppsNeedingAuth=true, optional {install_attempt_id}
   JSON body; response id must match and enabled must be true.
   The caller-provided marketplace name is not validated. *)
let install_remote_plugin ~send ~config ~auth_headers ~plugin_id
    ~install_attempt_id =
  match valid_base_url config with
  | Error err -> Error err
  | Ok () ->
      let url =
        build_url config.chatgpt_base_url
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
         send_and_decode ~send ~config ~auth_headers ~meth:"POST" ~url ~body
       with
       | Error err -> Error err
       | Ok json -> (
           match mutation_of_json url json with
           | Error err -> Error err
           | Ok response ->
               if response.mutation_id <> plugin_id then
                 Error
                   (Unexpected_plugin_id
                      { expected = plugin_id; actual = response.mutation_id })
               else if not response.mutation_enabled then
                 Error
                   (Unexpected_enabled_state
                      {
                        plugin_id;
                        expected_enabled = true;
                        actual_enabled = response.mutation_enabled;
                      })
               else Ok response.app_ids_needing_auth))

(* uninstall_remote_plugin mutation half (cache removal is the
   store track's writer): POST ps/plugins/{id}/uninstall;
   response id must match and enabled must be false. *)
let uninstall_remote_plugin ~send ~config ~auth_headers ~remote_plugin_id =
  match valid_base_url config with
  | Error err -> Error err
  | Ok () ->
      let url =
        build_url config.chatgpt_base_url
          ("/ps/plugins/" ^ remote_plugin_id ^ "/uninstall")
          []
      in
      (match
         send_and_decode ~send ~config ~auth_headers ~meth:"POST" ~url
           ~body:None
       with
       | Error err -> Error err
       | Ok json -> (
           match mutation_of_json url json with
           | Error err -> Error err
           | Ok response ->
               if response.mutation_id <> remote_plugin_id then
                 Error
                   (Unexpected_plugin_id
                      {
                        expected = remote_plugin_id;
                        actual = response.mutation_id;
                      })
               else if response.mutation_enabled then
                 Error
                   (Unexpected_enabled_state
                      {
                        plugin_id = response.mutation_id;
                        expected_enabled = false;
                        actual_enabled = response.mutation_enabled;
                      })
               else Ok ()))

(* ---------- npm_source.rs ---------- *)

let npm_plugin_source_staging_dir = "plugins/.marketplace-plugin-source-staging"
let npm_plugin_source_max_archive_bytes = 50 * 1024 * 1024
let npm_command = "npm"

(* pack_npm_package argv: npm pack --ignore-scripts
   --pack-destination <dir> [--registry <r>] -- <package[@version]> *)
let npm_pack_argv ~destination ~package ~version ~registry =
  let package_spec =
    match version with
    | Some version -> package ^ "@" ^ version
    | None -> package
  in
  [ "pack"; "--ignore-scripts"; "--pack-destination"; destination ]
  @ (match registry with Some r -> [ "--registry"; r ] | None -> [])
  @ [ "--"; package_spec ]

let npm_pack_failure ~status ~stdout ~stderr =
  Printf.sprintf "npm pack failed with status %s\nstdout:\n%s\nstderr:\n%s"
    status (U.trim stdout) (U.trim stderr)

let find_npm_package_archive archives =
  match archives with
  | [ archive ] -> Ok archive
  | archives ->
      Error
        (Printf.sprintf
           "npm pack completed with %d package archives; expected exactly one"
           (List.length archives))

let check_npm_archive_size size =
  if size > npm_plugin_source_max_archive_bytes then
    Error
      (Printf.sprintf
         "npm package archive is %d bytes, exceeding maximum size of %d bytes"
         size npm_plugin_source_max_archive_bytes)
  else Ok ()

let validate_npm_package_metadata ~package_json ~package =
  match J.of_string package_json with
  | Ok json -> (
      match
        Option.bind (strict_fields [ "name" ] json) (fun fields ->
            req_string fields "name")
      with
      | Some name ->
          if name <> package then
            Error
              (Printf.sprintf
                 "npm plugin package name '%s' does not match requested \
                  package '%s'"
                 name package)
          else Ok ()
      | None -> Error "failed to parse npm plugin package metadata: missing field `name`")
  | Error _ -> Error "failed to parse npm plugin package metadata: invalid JSON"
