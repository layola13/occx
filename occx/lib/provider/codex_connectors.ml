(* ChatGPT connectors listing + metadata.
   Upstream: chatgpt/src/{lib,chatgpt_client,connectors}.rs,
   connectors/src/{lib,app_info,merge,metadata,metadata_store}.rs
   (directory/merge/metadata surfaces consumed by chatgpt).
   Reuse: Codex_transport sqrequest sending; auth headers supplied
   by caller (Codex_provider_runtime). *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let directory_connectors_timeout_seconds = 60
let connector_metadata_timeout_seconds = 60
let default_apps_product_sku = "codex"
let connectors_cache_ttl_seconds = 3600.0
let oai_product_sku_header = "OAI-Product-Sku"

(* ---------- app_info.rs ---------- *)

type app_info = {
  id : string;
  name : string;
  description : string option;
  logo_url : string option;
  logo_url_dark : string option;
  icon_assets : (string * string) list option;
  icon_dark_assets : (string * string) list option;
  distribution_channel : string option;
  branding : J.t option;
  app_metadata : J.t option;
  labels : (string * string) list option;
  install_url : string option;
  is_accessible : bool;
  is_enabled : bool;
  plugin_display_names : string list;
}

let app_info_blank id =
  {
    id; name = id; description = None; logo_url = None; logo_url_dark = None;
    icon_assets = None; icon_dark_assets = None; distribution_channel = None;
    branding = None; app_metadata = None; labels = None; install_url = None;
    is_accessible = false; is_enabled = true; plugin_display_names = [];
  }

let string_map_of_json = function
  | J.Obj fields ->
      Some
        (List.filter_map
           (fun (k, v) -> match v with J.Str s -> Some (k, s) | _ -> None)
           fields)
  | _ -> None

let get_alias names j =
  List.find_map (fun name -> J.get name j) names

let get_string_alias names j =
  List.find_map (fun name -> J.get_string name j) names

let app_info_of_json j =
  match (J.get_string "id" j, J.get_string "name" j) with
  | Some id, Some name ->
      Some
        {
          id;
          name;
          description = J.get_string "description" j;
          logo_url = get_string_alias [ "logoUrl"; "logo_url" ] j;
          logo_url_dark = get_string_alias [ "logoUrlDark"; "logo_url_dark" ] j;
          icon_assets =
            Option.bind (get_alias [ "iconAssets"; "icon_assets" ] j)
              string_map_of_json;
          icon_dark_assets =
            Option.bind (get_alias [ "iconDarkAssets"; "icon_dark_assets" ] j)
              string_map_of_json;
          distribution_channel =
            get_string_alias [ "distributionChannel"; "distribution_channel" ] j;
          branding =
            (match J.get "branding" j with
             | Some J.Null | None -> None
             | some -> some);
          app_metadata =
            (match get_alias [ "appMetadata"; "app_metadata" ] j with
             | Some J.Null | None -> None
             | some -> some);
          labels = Option.bind (J.get "labels" j) string_map_of_json;
          install_url = get_string_alias [ "installUrl"; "install_url" ] j;
          is_accessible =
            Option.value
              (match J.get_bool "isAccessible" j with
               | Some b -> Some b
               | None -> J.get_bool "is_accessible" j)
              ~default:false;
          is_enabled =
            Option.value
              (match J.get_bool "isEnabled" j with
               | Some b -> Some b
               | None -> J.get_bool "is_enabled" j)
              ~default:true;
          plugin_display_names =
            (match get_alias [ "pluginDisplayNames"; "plugin_display_names" ] j with
             | Some (J.Arr items) -> List.filter_map J.as_string items
             | _ -> []);
        }
  | _ -> None

let non_empty_category = function
  | Some s ->
      let trimmed = String.trim s in
      if trimmed = "" then None else Some trimmed
  | None -> None

let app_category app =
  let from_branding =
    Option.bind app.branding (fun b -> non_empty_category (J.get_string "category" b))
  in
  match from_branding with
  | Some _ as c -> c
  | None ->
      Option.bind app.app_metadata (fun m ->
          match J.get_list "categories" m with
          | Some items ->
              List.find_map (fun item -> non_empty_category (J.as_string item)) items
          | None -> None)

(* connectors lib.rs slug/install url *)
let connector_name_slug name =
  (* Upstream iterates Rust chars: one '-' per Unicode scalar,
     not per UTF-8 byte.  Invalid bytes count as one char each. *)
  let buf = Buffer.create (String.length name) in
  let n = String.length name in
  let i = ref 0 in
  while !i < n do
    let c = name.[!i] in
    let code = Char.code c in
    if
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
    then begin
      Buffer.add_char buf (Char.lowercase_ascii c);
      incr i
    end
    else begin
      Buffer.add_char buf '-';
      let width =
        if code >= 0xF0 && !i + 3 < n then 4
        else if code >= 0xE0 && !i + 2 < n then 3
        else if code >= 0xC0 && !i + 1 < n then 2
        else 1
      in
      i := !i + width
    end
  done;
  let normalized = U.trim_end_matches '-' (Buffer.contents buf) in
  let normalized =
    let i = ref 0 in
    while !i < String.length normalized && normalized.[!i] = '-' do
      incr i
    done;
    String.sub normalized !i (String.length normalized - !i)
  in
  if normalized = "" then "app" else normalized

let connector_install_url ?(getenv = Sys.getenv_opt) name connector_id =
  let base =
    Option.value (getenv "CODEX_APP_SERVER_CHATGPT_BASE_URL")
      ~default:"https://chatgpt.com"
  in
  let origin = U.trim_end_matches '/' base in
  (* Rust trim_end_matches("/backend-api") strips repeatedly. *)
  let origin =
    let rec strip value =
      if U.ends_with ~suffix:"/backend-api" value then
        strip (String.sub value 0 (String.length value - 12))
      else value
    in
    strip origin
  in
  Printf.sprintf "%s/apps/%s/%s" origin (connector_name_slug name) connector_id

let connector_mention_slug app = connector_name_slug app.name
let sanitize_name name =
  String.map (fun c -> if c = '-' then '_' else c) (connector_name_slug name)

let sort_by_accessibility_and_name connectors =
  List.sort
    (fun a b ->
      match compare b.is_accessible a.is_accessible with
      | 0 -> (
          match String.compare a.name b.name with
          | 0 -> String.compare a.id b.id
          | c -> c)
      | c -> c)
    connectors

(* ---------- merge.rs ---------- *)

let merge_connectors connectors accessible =
  let merged = ref [] in
  let upsert app =
    if List.exists (fun a -> a.id = app.id) !merged then
      merged :=
        List.map (fun a -> if a.id = app.id then app else a) !merged
    else merged := !merged @ [ app ]
  in
  List.iter (fun c -> upsert { c with is_accessible = false }) connectors;
  List.iter
    (fun connector ->
      let connector = { connector with is_accessible = true } in
      match List.find_opt (fun a -> a.id = connector.id) !merged with
      | None -> upsert connector
      | Some existing ->
          let pick existing_v incoming =
            match (existing_v, incoming) with
            | None, Some _ -> incoming
            | _ -> existing_v
          in
          upsert
            {
              existing with
              is_accessible = true;
              name =
                (if existing.name = existing.id && connector.name <> connector.id
                 then connector.name
                 else existing.name);
              description = pick existing.description connector.description;
              logo_url = pick existing.logo_url connector.logo_url;
              logo_url_dark = pick existing.logo_url_dark connector.logo_url_dark;
              icon_assets = pick existing.icon_assets connector.icon_assets;
              icon_dark_assets =
                pick existing.icon_dark_assets connector.icon_dark_assets;
              distribution_channel =
                pick existing.distribution_channel connector.distribution_channel;
              plugin_display_names =
                existing.plugin_display_names @ connector.plugin_display_names;
            })
    accessible;
  let merged =
    List.map
      (fun connector ->
        let connector =
          match connector.install_url with
          | Some _ -> connector
          | None ->
              {
                connector with
                install_url =
                  Some (connector_install_url connector.name connector.id);
              }
        in
        let names = List.sort String.compare connector.plugin_display_names in
        let rec dedup = function
          | a :: (b :: _ as rest) when a = b -> dedup rest
          | a :: rest -> a :: dedup rest
          | [] -> []
        in
        { connector with plugin_display_names = dedup names })
      !merged
  in
  sort_by_accessibility_and_name merged

let plugin_connector_to_app_info connector_id =
  {
    (app_info_blank connector_id) with
    install_url = Some (connector_install_url connector_id connector_id);
  }

let merge_plugin_connectors connectors plugin_app_ids =
  let ids = ref (List.map (fun c -> c.id) connectors) in
  let merged = ref connectors in
  List.iter
    (fun connector_id ->
      if not (List.mem connector_id !ids) then begin
        ids := connector_id :: !ids;
        merged := !merged @ [ plugin_connector_to_app_info connector_id ]
      end)
    plugin_app_ids;
  sort_by_accessibility_and_name !merged

let merge_plugin_connectors_with_accessible plugin_app_ids accessible =
  let accessible_ids = List.map (fun c -> c.id) accessible in
  let plugin_connectors =
    plugin_app_ids
    |> List.filter (fun id -> List.mem id accessible_ids)
    |> List.map plugin_connector_to_app_info
  in
  merge_connectors plugin_connectors accessible

(* chatgpt connectors.rs wrappers *)
let merge_directory_and_plugin_connectors connectors plugin_apps =
  merge_plugin_connectors connectors plugin_apps

let connectors_for_plugin_apps connectors plugin_apps =
  let merged = merge_plugin_connectors connectors plugin_apps in
  let by_id = ref merged in
  List.filter_map
    (fun connector_id ->
      match List.find_opt (fun c -> c.id = connector_id) !by_id with
      | Some connector ->
          by_id := List.filter (fun c -> c.id <> connector_id) !by_id;
          Some connector
      | None -> None)
    plugin_apps

let merge_connectors_with_accessible connectors accessible all_loaded =
  let accessible =
    if all_loaded then
      let ids = List.map (fun c -> c.id) connectors in
      List.filter (fun c -> List.mem c.id ids) accessible
    else accessible
  in
  merge_connectors connectors accessible

(* ---------- directory listing (connectors lib.rs) ---------- *)

type directory_cache_key = {
  chatgpt_base_url : string;
  account_id : string option;
  chatgpt_user_id : string option;
  is_workspace_account : bool;
}

type cached_directory = {
  key : directory_cache_key;
  expires_at : float;
  connectors : app_info list;
}

let directory_cache : cached_directory option ref = ref None

let cached_directory_connectors_in_memory key =
  match !directory_cache with
  | Some cached when cached.key = key -> Some cached.connectors
  | _ -> None

let unexpired_directory_connectors key =
  match !directory_cache with
  | Some cached
    when cached.key = key && Unix.gettimeofday () < cached.expires_at ->
      Some cached.connectors
  | _ -> None

let normalize_connector_name name connector_id =
  let trimmed = String.trim name in
  if trimmed = "" then connector_id else trimmed

let normalize_connector_value = function
  | Some value ->
      let trimmed = String.trim value in
      if trimmed = "" then None else Some trimmed
  | None -> None

let is_hidden_directory_app j = J.get_string "visibility" j = Some "HIDDEN"

(* Field-wise merge of the typed branding/app_metadata structs:
   an existing non-null field wins, a missing/null one is filled
   from the incoming app; is_discoverable_app is OR-ed.  Keys are
   emitted in the camelCase wire spelling. *)
let merge_json_fields fields ~or_bool existing incoming =
  let as_obj = function Some (J.Obj _ as j) -> Some j | _ -> None in
  match (as_obj existing, as_obj incoming) with
  | None, incoming -> incoming
  | existing, None -> existing
  | Some existing, Some incoming ->
      let pick (camel, snake) =
        let present j =
          match J.get camel j with
          | Some J.Null | None -> (
              match J.get snake j with
              | Some J.Null | None -> None
              | some -> some)
          | some -> some
        in
        if List.mem camel or_bool || List.mem snake or_bool then
          let truthy = function Some (J.Bool true) -> true | _ -> false in
          Some
            ( camel,
              J.bool (truthy (present existing) || truthy (present incoming))
            )
        else
          match present existing with
          | Some value -> Some (camel, value)
          | None -> Option.map (fun value -> (camel, value)) (present incoming)
      in
      Some (J.obj (List.filter_map pick fields))

let merge_directory_apps apps =
  (* apps: (id, json) with AppInfo projection merged field-wise *)
  let merged = ref [] in
  List.iter
    (fun app ->
      match List.find_opt (fun a -> a.id = app.id) !merged with
      | None -> merged := !merged @ [ app ]
      | Some existing ->
          let pick_text existing_v incoming =
            match incoming with
            | Some v when String.trim v <> "" -> Some v
            | _ -> existing_v
          in
          let pick : 'a. 'a list option -> 'a list option -> 'a list option =
            fun existing_v incoming ->
            match (existing_v, incoming) with
            | None, Some _ -> incoming
            | Some [], Some (_ :: _) -> incoming
            | _ -> existing_v
          in
          let pick_opt : 'a. 'a option -> 'a option -> 'a option =
            fun existing_v incoming ->
            match (existing_v, incoming) with
            | None, Some _ -> incoming
            | _ -> existing_v
          in
          let updated =
            {
              existing with
              name =
                (if String.trim existing.name = "" && String.trim app.name <> ""
                 then app.name
                 else existing.name);
              description = pick_text existing.description app.description;
              logo_url = pick_opt existing.logo_url app.logo_url;
              logo_url_dark = pick_opt existing.logo_url_dark app.logo_url_dark;
              icon_assets = pick existing.icon_assets app.icon_assets;
              icon_dark_assets = pick existing.icon_dark_assets app.icon_dark_assets;
              distribution_channel =
                pick_opt existing.distribution_channel app.distribution_channel;
              branding =
                merge_json_fields
                  [ ("category", "category");
                    ("developer", "developer");
                    ("website", "website");
                    ("privacyPolicy", "privacy_policy");
                    ("termsOfService", "terms_of_service");
                    ("isDiscoverableApp", "is_discoverable_app") ]
                  ~or_bool:[ "isDiscoverableApp"; "is_discoverable_app" ]
                  existing.branding app.branding;
              app_metadata =
                merge_json_fields
                  [ ("review", "review");
                    ("categories", "categories");
                    ("subCategories", "sub_categories");
                    ("seoDescription", "seo_description");
                    ("screenshots", "screenshots");
                    ("developer", "developer");
                    ("version", "version");
                    ("versionId", "version_id");
                    ("versionNotes", "version_notes");
                    ( "firstPartyRequiresInstall",
                      "first_party_requires_install" );
                    ( "showInComposerWhenUnlinked",
                      "show_in_composer_when_unlinked" ) ]
                  ~or_bool:[] existing.app_metadata app.app_metadata;
              (* labels: only None is filled; an empty map stays. *)
              labels = pick_opt existing.labels app.labels;
            }
          in
          merged :=
            List.map (fun a -> if a.id = app.id then updated else a) !merged)
    apps;
  !merged

let directory_page_apps j =
  match J.get_list "apps" j with
  | Some items ->
      List.filter_map
        (fun item ->
          if is_hidden_directory_app item then None else app_info_of_json item)
        items
  | None -> []

let list_directory_connectors ~fetch_page =
  let rec loop next_token acc =
    let path =
      match next_token with
      | Some token ->
          Printf.sprintf "/connectors/directory/list?token=%s&external_logos=true"
            (U.percent_encode token)
      | None -> "/connectors/directory/list?external_logos=true"
    in
    match fetch_page path with
    | Error e -> Error e
    | Ok response ->
        let acc = acc @ directory_page_apps response in
        let next =
          match
            (J.get_string "next_token" response, J.get_string "nextToken" response)
          with
          | Some token, _ | None, Some token ->
              let trimmed = String.trim token in
              if trimmed = "" then None else Some trimmed
          | None, None -> None
        in
        (match next with None -> Ok acc | Some token -> loop (Some token) acc)
  in
  loop None []

let list_all_connectors_with_options ~cache_key ~is_workspace_account
    ~force_refetch ~fetch_page =
  match
    if force_refetch then None else unexpired_directory_connectors cache_key
  with
  | Some connectors -> Ok connectors
  | None -> (
      (* Upstream starts the workspace request before awaiting
         the paginated directory (tokio::join); a workspace
         failure is ignored, a directory failure propagates. *)
      let workspace_result =
        if is_workspace_account then
          Some
            (fetch_page
               "/connectors/directory/list_workspace?external_logos=true")
        else None
      in
      let directory_result = list_directory_connectors ~fetch_page in
      let apps_result =
        match (directory_result, workspace_result) with
        | Error e, _ -> Error e
        | Ok apps, Some (Ok response) ->
            Ok (apps @ directory_page_apps response)
        | Ok apps, _ -> Ok apps
      in
      match apps_result with
      | Error e -> Error e
      | Ok apps ->
          let connectors =
            merge_directory_apps apps
            |> List.map (fun connector ->
                   let install_url =
                     match connector.install_url with
                     | Some url -> url
                     | None -> connector_install_url connector.name connector.id
                   in
                   {
                     connector with
                     name = normalize_connector_name connector.name connector.id;
                     description = normalize_connector_value connector.description;
                     install_url = Some install_url;
                     is_accessible = false;
                   })
            |> List.sort (fun a b ->
                   match String.compare a.name b.name with
                   | 0 -> String.compare a.id b.id
                   | c -> c)
          in
          directory_cache :=
            Some
              {
                key = cache_key;
                expires_at = Unix.gettimeofday () +. connectors_cache_ttl_seconds;
                connectors;
              };
          Ok connectors)

(* ---------- chatgpt_client.rs ---------- *)

let chatgpt_url base_url path =
  U.trim_end_matches '/' base_url ^ "/"
  ^ (let p = ref path in
     while !p <> "" && (!p).[0] = '/' do
       p := String.sub !p 1 (String.length !p - 1)
     done;
     !p)

let chatgpt_request ~send ~base_url ~auth_headers ~uses_codex_backend
    ~account_id ~meth ~path ~body ~product_sku =
  if not uses_codex_backend then
    Error "ChatGPT backend requests require Codex backend auth"
  else if account_id = None then
    Error
      (if meth = "GET" then
         "ChatGPT account ID not available, please re-run `codex login`"
       else "ChatGPT account ID not available, please re-run codex login")
  else
    let url = chatgpt_url base_url path in
    let headers =
      auth_headers
      @ [ (oai_product_sku_header, product_sku);
          ("Content-Type", "application/json") ]
    in
    match send { T.meth; url; headers; body } with
    | Error _ -> Error "Failed to send request"
    | Ok resp ->
        if resp.T.status >= 200 && resp.T.status < 300 then
          match J.of_string resp.T.body with
          | Ok j -> Ok j
          | Error _ -> Error "Failed to parse JSON response"
        else
          Error
            (Printf.sprintf "Request failed with status %d: %s" resp.T.status
               resp.T.body)

let chatgpt_get ~send ~base_url ~auth_headers ~uses_codex_backend ~account_id
    ~path =
  chatgpt_request ~send ~base_url ~auth_headers ~uses_codex_backend ~account_id
    ~meth:"GET" ~path ~body:None ~product_sku:"codex"

let chatgpt_post ~send ~base_url ~auth_headers ~uses_codex_backend ~account_id
    ~path ~body ~product_sku =
  chatgpt_request ~send ~base_url ~auth_headers ~uses_codex_backend ~account_id
    ~meth:"POST" ~path ~body:(Some (J.to_string body)) ~product_sku

(* list_all_connectors (chatgpt connectors.rs) *)
let list_all_connectors ~send ~apps_enabled ~auth_available ~uses_codex_backend
    ~account_id ~chatgpt_user_id ~is_workspace_account ~base_url ~auth_headers
    ~force_refetch ~plugin_apps =
  if not apps_enabled then Ok []
  else if not auth_available then Error "ChatGPT auth not available"
  else
    let cache_key =
      {
        chatgpt_base_url = base_url;
        account_id;
        chatgpt_user_id;
        is_workspace_account;
      }
    in
    let fetch_page path =
      chatgpt_get ~send ~base_url ~auth_headers ~uses_codex_backend ~account_id
        ~path
    in
    match
      list_all_connectors_with_options ~cache_key ~is_workspace_account
        ~force_refetch ~fetch_page
    with
    | Ok connectors -> Ok (merge_directory_and_plugin_connectors connectors plugin_apps)
    | Error e -> Error e

let list_cached_all_connectors ~apps_enabled ~auth_available ~cache_key
    ~plugin_apps =
  if not apps_enabled then Some []
  else if not auth_available then None
  else
    match cached_directory_connectors_in_memory cache_key with
    | None -> None
    | Some connectors ->
        Some (merge_directory_and_plugin_connectors connectors plugin_apps)

(* ---------- connector metadata (metadata_store + batch) ---------- *)

type tool_summary = {
  tool_name : string;
  title : string option;
  tool_description : string;
  tool_is_enabled : bool;
  disabled_reason : string option;
  is_read_only : bool;
}

type connector_metadata = {
  meta_id : string;
  meta_name : string;
  meta_description : string option;
  icon_url : string option;
  icon_url_dark : string option;
  meta_distribution_channel : string option;
  tool_summaries : tool_summary list option;
}

let batch_app_to_metadata j =
  match (J.get_string "id" j, J.get_string "name" j) with
  | Some id, Some name ->
      let tools =
        match J.get_list "tools" j with
        | None -> None
        | Some items ->
            Some
              (List.filter_map
                 (fun tool ->
                   match
                     (J.get_string "name" tool, J.get_string "description" tool)
                   with
                   | Some tool_name, Some tool_description ->
                       Some
                         {
                           tool_name;
                           title = J.get_string "title" tool;
                           tool_description;
                           tool_is_enabled =
                             Option.value (J.get_bool "is_enabled" tool)
                               ~default:true;
                           disabled_reason = J.get_string "disabled_reason" tool;
                           is_read_only =
                             Option.value (J.get_bool "is_read_only" tool)
                               ~default:false;
                         }
                   | _ -> None)
                 items)
      in
      Some
        {
          meta_id = id;
          meta_name = name;
          meta_description = J.get_string "description" j;
          icon_url = J.get_string "icon_url" j;
          icon_url_dark =
            get_string_alias [ "icon_dark_url"; "icon_url_dark" ] j;
          meta_distribution_channel = J.get_string "distribution_channel" j;
          tool_summaries = tools;
        }
  | _ -> None

type metadata_scope = {
  backend_base_url : string;
  scope_account_id : string option;
  scope_user_id : string option;
  scope_is_workspace : bool;
}

type cached_metadata = { metadata : connector_metadata; expires_at : float }

let metadata_cache : (metadata_scope * (string * cached_metadata) list) list ref =
  ref []

let metadata_fresh_records scope ids include_tools =
  let now = Unix.gettimeofday () in
  match List.assoc_opt scope !metadata_cache with
  | None -> []
  | Some records ->
      let ids =
        List.fold_right
          (fun id acc -> if List.mem id acc then acc else id :: acc)
          ids []
      in
      List.filter_map
        (fun id ->
          match List.assoc_opt id records with
          | Some record
            when now < record.expires_at
                 && ((not include_tools)
                     || record.metadata.tool_summaries <> None) ->
              Some (id, record.metadata)
          | _ -> None)
        ids

let metadata_commit scope records =
  if records <> [] then begin
    let now = Unix.gettimeofday () in
    let expires_at = now +. connectors_cache_ttl_seconds in
    let existing =
      Option.value (List.assoc_opt scope !metadata_cache) ~default:[]
    in
    let updated =
      List.fold_left
        (fun acc metadata ->
          let skip =
            metadata.tool_summaries = None
            && match List.assoc_opt metadata.meta_id acc with
               | Some record ->
                   now < record.expires_at
                   && record.metadata.tool_summaries <> None
               | None -> false
          in
          if skip then acc
          else
            (metadata.meta_id, { metadata; expires_at })
            :: List.remove_assoc metadata.meta_id acc)
        existing records
    in
    metadata_cache :=
      (scope, updated) :: List.remove_assoc scope !metadata_cache
  end

let read_connector_metadata ~send ~base_url ~auth_headers ~uses_codex_backend
    ~account_id ~chatgpt_user_id ~is_workspace_account ~app_ids ~include_tools
    ~product_sku =
  if not uses_codex_backend then
    Error "ChatGPT backend requests require Codex backend auth"
  else if account_id = None then
    Error "ChatGPT account ID not available, please re-run codex login"
  else
    let scope =
      {
        backend_base_url = base_url;
        scope_account_id = account_id;
        scope_user_id = chatgpt_user_id;
        scope_is_workspace = is_workspace_account;
      }
    in
    let by_id = ref (metadata_fresh_records scope app_ids include_tools) in
    let missing_ids =
      List.filter (fun id -> not (List.mem_assoc id !by_id)) app_ids
    in
    let fetch_result =
      if missing_ids = [] then Ok ()
      else
        let body =
          J.obj
            [ ("app_ids", J.arr (List.map J.str missing_ids));
              ("include_tools", J.bool include_tools) ]
        in
        match
          chatgpt_post ~send ~base_url ~auth_headers ~uses_codex_backend
            ~account_id ~path:"/ps/apps/batch" ~body
            ~product_sku:(Option.value product_sku ~default:default_apps_product_sku)
        with
        | Error e -> Error e
        | Ok response ->
            let requested = ref missing_ids in
            let fetched =
              match J.get_list "apps" response with
              | Some items ->
                  List.filter_map
                    (fun item ->
                      match batch_app_to_metadata item with
                      | Some metadata when List.mem metadata.meta_id !requested ->
                          requested :=
                            List.filter (fun id -> id <> metadata.meta_id) !requested;
                          Some metadata
                      | _ -> None)
                    items
              | None -> []
            in
            metadata_commit scope fetched;
            by_id :=
              !by_id
              @ List.map (fun m -> (m.meta_id, m)) fetched;
            Ok ()
    in
    match fetch_result with
    | Error e -> Error e
    | Ok () ->
        let apps = ref [] and missing = ref [] in
        List.iter
          (fun app_id ->
            match List.assoc_opt app_id !by_id with
            | Some metadata ->
                let metadata =
                  if include_tools then metadata
                  else { metadata with tool_summaries = None }
                in
                apps := !apps @ [ metadata ]
            | None -> missing := !missing @ [ app_id ])
          app_ids;
        Ok (!apps, !missing)
