(* Completeness deepening round 69 (2026-12-26):
   connector directory serde strictness execution本体,
   semantic 1:1 at 52baeae.  Upstream shape: connectors/src/
   app_info.rs (AppInfo/AppBranding/AppReview/AppScreenshot/
   AppMetadata, rename_all camelCase), connectors/src/lib.rs
   (DirectoryApp snake_case with camelCase aliases,
   DirectoryListResponse), connectors/src/directory_cache.rs
   (ConnectorDirectoryDiskCache envelope), and chatgpt/src/
   connectors.rs (BatchApp/BatchAppToolSummary/GetAppsResponse).
   Earlier rounds executed the directory merge/cache/pagination
   layer; this module executes the typed-decode strictness
   surface with negative probes.
   Deviations fixed this round: one fail-open decoder served
   both AppInfo and DirectoryApp, accepting either spelling
   everywhere, dropping wrong-typed fields, keeping the last
   duplicated known field, filtering non-string map/list
   elements, and passing branding/app_metadata through raw;
   directory pages dropped malformed apps (including hidden
   ones, which upstream decodes before filtering) instead of
   failing the page; the batch metadata decoder dropped
   malformed apps/tools instead of failing the response; and
   the disk-cache envelope accepted duplicated fields and
   non-u8 schema_version spellings.
   Overlap registered only: shaping from Codex_connectors and
   Codex_connector_runtime, and the BatchApp shaping copy in
   the chatgpt-local wire semantics module; nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module C = Codex_connectors
module R = Codex_connector_runtime
module T = Codex_transport
module J = Codex_json

let registry =
  [
    "app info minimal defaults";
    "app info full camel values";
    "app info snake logo ignored";
    "app info snake accessible enabled ignored";
    "app info snake plugin names ignored";
    "app info unknown field ignored";
    "app info duplicated unknown ignored";
    "app info option nulls none";
    "app info missing id rejected";
    "app info missing name rejected";
    "app info id number rejected";
    "app info name null rejected";
    "app info entry array rejected";
    "app info description number rejected";
    "app info logo url bool rejected";
    "app info logo url dark number rejected";
    "app info distribution channel array rejected";
    "app info install url number rejected";
    "app info icon assets string rejected";
    "app info icon assets value number rejected";
    "app info icon assets empty kept";
    "app info icon assets duplicate key last wins";
    "app info labels value bool rejected";
    "app info icon dark assets array rejected";
    "app info accessible string rejected";
    "app info accessible null rejected";
    "app info enabled number rejected";
    "app info enabled null rejected";
    "app info plugin names string rejected";
    "app info plugin names element number rejected";
    "app info plugin names null rejected";
    "app info duplicate id rejected";
    "app info duplicate logo url rejected";
    "app info duplicate description rejected";
    "branding valid normalized";
    "branding missing discoverable rejected";
    "branding discoverable string rejected";
    "branding category number rejected";
    "branding website number rejected";
    "branding privacy snake ignored";
    "branding terms array rejected";
    "branding duplicate category rejected";
    "branding string rejected";
    "branding unknown field ignored";
    "metadata valid normalized";
    "metadata review missing status rejected";
    "metadata review status number rejected";
    "metadata review duplicate status rejected";
    "metadata review string rejected";
    "metadata categories element number rejected";
    "metadata categories string rejected";
    "metadata subcategories element bool rejected";
    "metadata subcategories snake ignored";
    "metadata seo description number rejected";
    "metadata version bool rejected";
    "metadata version id number rejected";
    "metadata first party string rejected";
    "metadata show in composer number rejected";
    "metadata duplicate version rejected";
    "metadata unknown field ignored";
    "screenshot camel valid";
    "screenshot snake aliases valid";
    "screenshot missing user prompt rejected";
    "screenshot user prompt number rejected";
    "screenshot file id alias duplicate rejected";
    "screenshot user prompt alias duplicate rejected";
    "screenshot non object rejected";
    "screenshots string rejected";
    "category branding wins";
    "category metadata first nonempty";
    "directory app snake primary";
    "directory app camel aliases";
    "directory app logo both spellings rejected";
    "directory app metadata both spellings rejected";
    "directory app duplicate id rejected";
    "directory app visibility hidden pair";
    "directory app visibility number rejected";
    "directory app install url ignored";
    "directory app accessible ignored";
    "directory app plugin names ignored";
    "directory app branding missing discoverable rejected";
    "directory app labels value number rejected";
    "directory app description number rejected";
    "directory app unknown field ignored";
    "directory app missing name rejected";
    "directory list empty next none";
    "directory list next token snake";
    "directory list next token camel alias";
    "directory list next token both rejected";
    "directory list next token number rejected";
    "directory list next token null none";
    "directory list missing apps rejected";
    "directory list apps object rejected";
    "directory list duplicate apps rejected";
    "directory list unknown top ignored";
    "directory list non object rejected";
    "directory list malformed second rejected";
    "directory list malformed hidden rejected";
    "directory page hidden filtered";
    "directory page malformed none";
    "directory fetch malformed page parse error";
    "directory fetch pagination token trimmed";
    "directory fetch second page malformed error";
    "workspace malformed page ignored";
    "workspace valid appended directory malformed propagates";
    "batch app minimal defaults";
    "batch app full tools";
    "batch app dark alias";
    "batch app dark both spellings rejected";
    "batch app duplicate id rejected";
    "batch app missing name rejected";
    "batch app description number rejected";
    "batch app icon url bool rejected";
    "batch app distribution number rejected";
    "batch app tools string rejected";
    "batch app tools null none";
    "batch tool missing description rejected";
    "batch tool title number rejected";
    "batch tool enabled string rejected";
    "batch tool enabled null true";
    "batch tool read only null rejected";
    "batch tool duplicate name rejected";
    "batch app unknown field ignored";
    "get apps missing apps rejected";
    "get apps duplicate apps rejected";
    "get apps malformed element rejected";
    "read metadata malformed response parse error";
    "disk cache valid envelope";
    "disk cache schema two rejected";
    "disk cache schema fraction rejected";
    "disk cache schema 256 rejected";
    "disk cache schema hex spelling rejected";
    "disk cache duplicate schema rejected";
    "disk cache missing connectors rejected";
    "disk cache malformed entry rejected";
    "disk cache unknown top ignored";
    "app info wire roundtrip";
  ]

let registry_count = List.length registry

let base_fields = [ ("id", J.str "alpha"); ("name", J.str "Alpha") ]
let base = J.obj base_fields

let set_on name value = function
  | J.Obj fields ->
      J.Obj ((name, value) :: List.filter (fun (k, _) -> k <> name) fields)
  | other -> other

let set name value = set_on name value base

let drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) base_fields)

let add_on name value = function
  | J.Obj fields -> J.Obj (fields @ [ (name, value) ])
  | other -> other

let add name value = add_on name value base

let branding_fields =
  [ ("category", J.str "tools");
    ("developer", J.str "dev");
    ("website", J.str "https://example.com");
    ("privacyPolicy", J.str "https://example.com/privacy");
    ("termsOfService", J.str "https://example.com/terms");
    ("isDiscoverableApp", J.bool true) ]

let branding = J.obj branding_fields
let branding_set name value = set_on name value branding
let branding_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) branding_fields)
let branding_add name value = add_on name value branding

let metadata_fields =
  [ ("review", J.obj [ ("status", J.str "approved") ]);
    ("categories", J.arr [ J.str "tools" ]);
    ("subCategories", J.arr [ J.str "search" ]);
    ("seoDescription", J.str "seo");
    ( "screenshots",
      J.arr
        [ J.obj
            [ ("url", J.str "https://example.com/shot.png");
              ("fileId", J.str "file-1");
              ("userPrompt", J.str "find things") ] ] );
    ("developer", J.str "dev");
    ("version", J.str "1.0");
    ("versionId", J.str "v1");
    ("versionNotes", J.str "notes");
    ("firstPartyRequiresInstall", J.bool false);
    ("showInComposerWhenUnlinked", J.bool true) ]

let metadata = J.obj metadata_fields
let metadata_set name value = set_on name value metadata
let metadata_add name value = add_on name value metadata

let screenshot value =
  metadata_set "screenshots" (J.arr [ value ])

let app_ok j = Option.is_some (C.app_info_of_json j)
let app_err j = Option.is_none (C.app_info_of_json j)

let app_val pred j =
  match C.app_info_of_json j with Some app -> pred app | None -> false

let dir_val pred j =
  match C.directory_app_of_json j with
  | Some (app, visibility) -> pred app visibility
  | None -> false

let dir_err j = Option.is_none (C.directory_app_of_json j)

let list_val pred j =
  match C.directory_list_response_of_json j with
  | Some (apps, next_token) -> pred apps next_token
  | None -> false

let list_err j = Option.is_none (C.directory_list_response_of_json j)

let page apps = J.obj [ ("apps", J.arr apps) ]

let batch_fields = [ ("id", J.str "alpha"); ("name", J.str "Alpha") ]
let batch_base = J.obj batch_fields
let batch_set name value = set_on name value batch_base
let batch_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) batch_fields)
let batch_add name value = add_on name value batch_base

let tool_fields =
  [ ("name", J.str "search"); ("description", J.str "Search Alpha") ]

let tool_base = J.obj tool_fields
let tool_set name value = set_on name value tool_base
let tool_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) tool_fields)
let tool_add name value = add_on name value tool_base
let batch_tool tool = batch_set "tools" (J.arr [ tool ])

let batch_val pred j =
  match C.batch_app_to_metadata j with
  | Some metadata -> pred metadata
  | None -> false

let batch_err j = Option.is_none (C.batch_app_to_metadata j)

let disk schema connectors =
  J.obj [ ("schema_version", schema); ("connectors", connectors) ]

let disk_val pred j =
  match R.directory_disk_cache_of_json j with
  | Some apps -> pred apps
  | None -> false

let disk_err j = Option.is_none (R.directory_disk_cache_of_json j)

let cache_key tag =
  { C.chatgpt_base_url = "https://example.com/" ^ tag;
    account_id = Some "account";
    chatgpt_user_id = Some "user";
    is_workspace_account = true }

let production_agrees () =
  (app_val
     (fun app ->
       (not app.C.is_accessible) && app.C.is_enabled
       && app.C.plugin_display_names = [] && app.C.description = None
       && app.C.install_url = None)
     base)
  && (app_val
        (fun app ->
          app.C.logo_url = Some "https://example.com/logo.png"
          && app.C.icon_assets = Some [ ("256", "icon.png") ]
          && app.C.labels = Some [ ("tier", "free") ]
          && app.C.install_url = Some "https://example.com/install"
          && app.C.is_accessible && not app.C.is_enabled
          && app.C.plugin_display_names = [ "Alpha Plugin" ])
        (J.obj
           (base_fields
           @ [ ("logoUrl", J.str "https://example.com/logo.png");
               ("iconAssets", J.obj [ ("256", J.str "icon.png") ]);
               ("labels", J.obj [ ("tier", J.str "free") ]);
               ("installUrl", J.str "https://example.com/install");
               ("isAccessible", J.bool true);
               ("isEnabled", J.bool false);
               ("pluginDisplayNames", J.arr [ J.str "Alpha Plugin" ]) ])))
  && (app_val (fun app -> app.C.logo_url = None)
        (add "logo_url" (J.str "https://example.com/logo.png")))
  && (app_val
        (fun app -> (not app.C.is_accessible) && app.C.is_enabled)
        (add "is_accessible" (J.bool true)
         |> add_on "is_enabled" (J.bool false)))
  && (app_val (fun app -> app.C.plugin_display_names = [])
        (add "plugin_display_names" (J.arr [ J.str "Alpha Plugin" ])))
  && (app_ok (add "future_field" (J.int 7)))
  && (app_ok (add "future_field" (J.int 1) |> add_on "future_field" (J.int 2)))
  && (app_val
        (fun app ->
          app.C.description = None && app.C.branding = None
          && app.C.app_metadata = None && app.C.labels = None)
        (set "description" J.null |> set_on "branding" J.null
         |> set_on "appMetadata" J.null |> set_on "labels" J.null))
  && (app_err (drop "id"))
  && (app_err (drop "name"))
  && (app_err (set "id" (J.int 1)))
  && (app_err (set "name" J.null))
  && (app_err (J.arr []))
  && (app_err (set "description" (J.int 1)))
  && (app_err (set "logoUrl" (J.bool true)))
  && (app_err (set "logoUrlDark" (J.int 1)))
  && (app_err (set "distributionChannel" (J.arr [])))
  && (app_err (set "installUrl" (J.int 1)))
  && (app_err (set "iconAssets" (J.str "icon.png")))
  && (app_err (set "iconAssets" (J.obj [ ("256", J.int 1) ])))
  && (app_val (fun app -> app.C.icon_assets = Some [])
        (set "iconAssets" (J.obj [])))
  && (app_val
        (fun app -> app.C.icon_assets = Some [ ("256", "new.png") ])
        (set "iconAssets"
           (J.obj [ ("256", J.str "old.png"); ("256", J.str "new.png") ])))
  && (app_err (set "labels" (J.obj [ ("tier", J.bool true) ])))
  && (app_err (set "iconDarkAssets" (J.arr [])))
  && (app_err (set "isAccessible" (J.str "yes")))
  && (app_err (set "isAccessible" J.null))
  && (app_err (set "isEnabled" (J.int 1)))
  && (app_err (set "isEnabled" J.null))
  && (app_err (set "pluginDisplayNames" (J.str "Alpha")))
  && (app_err (set "pluginDisplayNames" (J.arr [ J.int 1 ])))
  && (app_err (set "pluginDisplayNames" J.null))
  && (app_err (add "id" (J.str "beta")))
  && (app_err
        (set "logoUrl" (J.str "a.png")
         |> add_on "logoUrl" (J.str "b.png")))
  && (app_err (add "description" J.null |> add_on "description" (J.str "x")))
  && (app_val
        (fun app ->
          match app.C.branding with
          | Some decoded ->
              J.get_string "category" decoded = Some "tools"
              && J.get_bool "isDiscoverableApp" decoded = Some true
          | None -> false)
        (set "branding" branding))
  && (app_err (set "branding" (branding_drop "isDiscoverableApp")))
  && (app_err (set "branding" (branding_set "isDiscoverableApp" (J.str "yes"))))
  && (app_err (set "branding" (branding_set "category" (J.int 1))))
  && (app_err (set "branding" (branding_set "website" (J.int 1))))
  && (app_val
        (fun app ->
          match app.C.branding with
          | Some decoded -> J.get "privacyPolicy" decoded = Some J.null
          | None -> false)
        (set "branding"
           (J.obj
              [ ("privacy_policy", J.str "https://example.com/privacy");
                ("isDiscoverableApp", J.bool false) ])))
  && (app_err (set "branding" (branding_set "termsOfService" (J.arr []))))
  && (app_err (set "branding" (branding_add "category" (J.str "other"))))
  && (app_err (set "branding" (J.str "tools")))
  && (app_ok (set "branding" (branding_add "future" (J.int 1))))
  && (app_val
        (fun app ->
          match app.C.app_metadata with
          | Some decoded ->
              J.get_string "version" decoded = Some "1.0"
              && (match J.get "review" decoded with
                  | Some review -> J.get_string "status" review = Some "approved"
                  | None -> false)
          | None -> false)
        (set "appMetadata" metadata))
  && (app_err (set "appMetadata" (metadata_set "review" (J.obj []))))
  && (app_err
        (set "appMetadata"
           (metadata_set "review" (J.obj [ ("status", J.int 1) ]))))
  && (app_err
        (set "appMetadata"
           (metadata_set "review"
              (J.obj [ ("status", J.str "a"); ("status", J.str "b") ]))))
  && (app_err (set "appMetadata" (metadata_set "review" (J.str "approved"))))
  && (app_err
        (set "appMetadata" (metadata_set "categories" (J.arr [ J.int 1 ]))))
  && (app_err (set "appMetadata" (metadata_set "categories" (J.str "tools"))))
  && (app_err
        (set "appMetadata"
           (metadata_set "subCategories" (J.arr [ J.bool true ]))))
  && (app_val
        (fun app ->
          match app.C.app_metadata with
          | Some decoded -> J.get "subCategories" decoded = Some J.null
          | None -> false)
        (set "appMetadata"
           (J.obj [ ("sub_categories", J.arr [ J.str "search" ]) ])))
  && (app_err (set "appMetadata" (metadata_set "seoDescription" (J.int 1))))
  && (app_err (set "appMetadata" (metadata_set "version" (J.bool true))))
  && (app_err (set "appMetadata" (metadata_set "versionId" (J.int 1))))
  && (app_err
        (set "appMetadata"
           (metadata_set "firstPartyRequiresInstall" (J.str "yes"))))
  && (app_err
        (set "appMetadata"
           (metadata_set "showInComposerWhenUnlinked" (J.int 1))))
  && (app_err (set "appMetadata" (metadata_add "version" (J.str "2.0"))))
  && (app_ok (set "appMetadata" (metadata_add "future" (J.int 1))))
  && (app_val
        (fun app ->
          match app.C.app_metadata with
          | Some decoded -> (
              match J.get_list "screenshots" decoded with
              | Some [ shot ] -> J.get_string "fileId" shot = Some "file-1"
              | _ -> false)
          | None -> false)
        (set "appMetadata" metadata))
  && (app_val
        (fun app ->
          match app.C.app_metadata with
          | Some decoded -> (
              match J.get_list "screenshots" decoded with
              | Some [ shot ] ->
                  J.get_string "fileId" shot = Some "file-1"
                  && J.get_string "userPrompt" shot = Some "find things"
              | _ -> false)
          | None -> false)
        (set "appMetadata"
           (screenshot
              (J.obj
                 [ ("file_id", J.str "file-1");
                   ("user_prompt", J.str "find things") ]))))
  && (app_err
        (set "appMetadata"
           (screenshot (J.obj [ ("url", J.str "https://example.com/s.png") ]))))
  && (app_err
        (set "appMetadata"
           (screenshot (J.obj [ ("userPrompt", J.int 1) ]))))
  && (app_err
        (set "appMetadata"
           (screenshot
              (J.obj
                 [ ("fileId", J.str "a"); ("file_id", J.str "b");
                   ("userPrompt", J.str "find") ]))))
  && (app_err
        (set "appMetadata"
           (screenshot
              (J.obj
                 [ ("userPrompt", J.str "a"); ("user_prompt", J.str "b") ]))))
  && (app_err (set "appMetadata" (screenshot (J.str "shot"))))
  && (app_err (set "appMetadata" (metadata_set "screenshots" (J.str "shot"))))
  && (app_val (fun app -> C.app_category app = Some "tools")
        (set "branding" branding |> set_on "appMetadata" metadata))
  && (app_val (fun app -> C.app_category app = Some "search")
        (set "appMetadata"
           (J.obj
              [ ("categories", J.arr [ J.str "  "; J.str " search " ]) ])))
  && (dir_val
        (fun app visibility ->
          app.C.logo_url = Some "logo.png"
          && app.C.distribution_channel = Some "public"
          && visibility = None && not app.C.is_accessible
          && app.C.is_enabled)
        (J.obj
           (base_fields
           @ [ ("logo_url", J.str "logo.png");
               ("distribution_channel", J.str "public") ])))
  && (dir_val
        (fun app _ ->
          app.C.logo_url = Some "logo.png"
          && app.C.icon_assets = Some [ ("256", "icon.png") ])
        (J.obj
           (base_fields
           @ [ ("logoUrl", J.str "logo.png");
               ("iconAssets", J.obj [ ("256", J.str "icon.png") ]) ])))
  && (dir_err
        (J.obj
           (base_fields
           @ [ ("logo_url", J.str "a.png"); ("logoUrl", J.str "b.png") ])))
  && (dir_err
        (J.obj
           (base_fields
           @ [ ("app_metadata", metadata); ("appMetadata", metadata) ])))
  && (dir_err (add "id" (J.str "beta")))
  && (dir_val (fun _ visibility -> visibility = Some "HIDDEN")
        (add "visibility" (J.str "HIDDEN")))
  && (dir_err (add "visibility" (J.int 1)))
  && (dir_val (fun app _ -> app.C.install_url = None)
        (add "installUrl" (J.str "https://example.com/install")))
  && (dir_val (fun app _ -> not app.C.is_accessible)
        (add "isAccessible" (J.bool true)))
  && (dir_val (fun app _ -> app.C.plugin_display_names = [])
        (add "pluginDisplayNames" (J.arr [ J.str "Alpha Plugin" ])))
  && (dir_err (set "branding" (branding_drop "isDiscoverableApp")))
  && (dir_err (set "labels" (J.obj [ ("tier", J.int 1) ])))
  && (dir_err (set "description" (J.int 1)))
  && (dir_val (fun app _ -> app.C.id = "alpha") (add "future" (J.int 1)))
  && (dir_err (drop "name"))
  && (list_val (fun apps next -> apps = [] && next = None) (page []))
  && (list_val (fun _ next -> next = Some "tok")
        (J.obj [ ("apps", J.arr []); ("next_token", J.str "tok") ]))
  && (list_val (fun _ next -> next = Some "tok")
        (J.obj [ ("apps", J.arr []); ("nextToken", J.str "tok") ]))
  && (list_err
        (J.obj
           [ ("apps", J.arr []); ("next_token", J.str "a");
             ("nextToken", J.str "b") ]))
  && (list_err (J.obj [ ("apps", J.arr []); ("next_token", J.int 1) ]))
  && (list_val (fun _ next -> next = None)
        (J.obj [ ("apps", J.arr []); ("next_token", J.null) ]))
  && (list_err (J.obj []))
  && (list_err (J.obj [ ("apps", J.obj []) ]))
  && (list_err (J.obj [ ("apps", J.arr []); ("apps", J.arr []) ]))
  && (list_val (fun apps _ -> apps = [])
        (J.obj [ ("apps", J.arr []); ("future", J.int 1) ]))
  && (list_err (J.arr []))
  && (list_err (page [ base; drop "name" ]))
  && (list_err
        (page
           [ J.obj
               [ ("id", J.str "beta"); ("visibility", J.str "HIDDEN") ] ]))
  && (C.directory_page_apps
        (page [ base; add "visibility" (J.str "HIDDEN") |> set_on "id" (J.str "beta") ])
      |> Option.map (List.map (fun app -> app.C.id))
      = Some [ "alpha" ])
  && (C.directory_page_apps (page [ drop "name" ]) = None)
  && (C.list_directory_connectors
        ~fetch_page:(fun _ -> Ok (page [ drop "name" ]))
      = Error "Failed to parse JSON response")
  && (let paths = ref [] in
      let fetch_page path =
        paths := path :: !paths;
        if List.length !paths = 1 then
          Ok
            (J.obj
               [ ("apps", J.arr [ base ]);
                 ("next_token", J.str " tok ") ])
        else Ok (page [])
      in
      match C.list_directory_connectors ~fetch_page with
      | Ok [ app ] ->
          app.C.id = "alpha"
          && List.rev !paths
             = [ "/connectors/directory/list?external_logos=true";
                 "/connectors/directory/list?token=tok&external_logos=true" ]
      | _ -> false)
  && (let calls = ref 0 in
      let fetch_page _ =
        incr calls;
        if !calls = 1 then
          Ok (J.obj [ ("apps", J.arr []); ("next_token", J.str "tok") ])
        else Ok (page [ drop "name" ])
      in
      C.list_directory_connectors ~fetch_page
      = Error "Failed to parse JSON response")
  && (let fetch_page path =
        if String.length path > 30
           && String.sub path 0 30 = "/connectors/directory/list_wor"
        then Ok (page [ drop "name" ])
        else Ok (page [ base ])
      in
      match
        C.list_all_connectors_with_options ~cache_key:(cache_key "r69a")
          ~is_workspace_account:true ~force_refetch:true ~fetch_page
      with
      | Ok [ app ] -> app.C.id = "alpha"
      | _ -> false)
  && (let fetch_page path =
        if String.length path > 30
           && String.sub path 0 30 = "/connectors/directory/list_wor"
        then Ok (page [ set "id" (J.str "beta") |> set_on "name" (J.str "Beta") ])
        else Ok (page [ drop "name" ])
      in
      C.list_all_connectors_with_options ~cache_key:(cache_key "r69b")
        ~is_workspace_account:true ~force_refetch:true ~fetch_page
      = Error "Failed to parse JSON response")
  && (batch_val
        (fun metadata ->
          metadata.C.meta_description = None
          && metadata.C.icon_url_dark = None
          && metadata.C.tool_summaries = None)
        batch_base)
  && (batch_val
        (fun metadata ->
          metadata.C.icon_url_dark = Some "dark.png"
          && (match metadata.C.tool_summaries with
              | Some [ tool ] ->
                  tool.C.tool_name = "search" && tool.C.tool_is_enabled
                  && tool.C.is_read_only
              | _ -> false))
        (J.obj
           (batch_fields
           @ [ ("icon_dark_url", J.str "dark.png");
               ( "tools",
                 J.arr
                   [ J.obj
                       (tool_fields
                       @ [ ("title", J.str "Search");
                           ("is_read_only", J.bool true) ]) ] ) ])))
  && (batch_val
        (fun metadata -> metadata.C.icon_url_dark = Some "dark.png")
        (batch_set "icon_url_dark" (J.str "dark.png")))
  && (batch_err
        (batch_set "icon_dark_url" (J.str "a.png")
         |> add_on "icon_url_dark" (J.str "b.png")))
  && (batch_err (batch_add "id" (J.str "beta")))
  && (batch_err (batch_drop "name"))
  && (batch_err (batch_set "description" (J.int 1)))
  && (batch_err (batch_set "icon_url" (J.bool true)))
  && (batch_err (batch_set "distribution_channel" (J.int 1)))
  && (batch_err (batch_set "tools" (J.str "search")))
  && (batch_val (fun metadata -> metadata.C.tool_summaries = None)
        (batch_set "tools" J.null))
  && (batch_err (batch_tool (tool_drop "description")))
  && (batch_err (batch_tool (tool_set "title" (J.int 1))))
  && (batch_err (batch_tool (tool_set "is_enabled" (J.str "yes"))))
  && (batch_val
        (fun metadata ->
          match metadata.C.tool_summaries with
          | Some [ tool ] -> tool.C.tool_is_enabled
          | _ -> false)
        (batch_tool (tool_set "is_enabled" J.null)))
  && (batch_err (batch_tool (tool_set "is_read_only" J.null)))
  && (batch_err (batch_tool (tool_add "name" (J.str "other"))))
  && (batch_val (fun metadata -> metadata.C.meta_id = "alpha")
        (batch_add "actions" (J.arr [ J.int 1 ])))
  && (C.get_apps_response_of_json (J.obj []) = None)
  && (C.get_apps_response_of_json
        (J.obj [ ("apps", J.arr []); ("apps", J.arr []) ])
      = None)
  && (C.get_apps_response_of_json (page [ batch_base; batch_drop "name" ])
      = None)
  && (C.read_connector_metadata
        ~send:(fun _ ->
          Ok
            { T.status = 200;
              headers = [];
              body = "{\"apps\":[{\"id\":\"alpha\"}]}" })
        ~base_url:"https://example.com/r69" ~auth_headers:[]
        ~uses_codex_backend:true ~account_id:(Some "account")
        ~chatgpt_user_id:(Some "user") ~is_workspace_account:false
        ~app_ids:[ "alpha" ] ~include_tools:false ~product_sku:None
      = Error "Failed to parse JSON response")
  && (disk_val (fun apps -> List.map (fun app -> app.C.id) apps = [ "alpha" ])
        (disk (J.int 1) (J.arr [ base ])))
  && (disk_err (disk (J.int 2) (J.arr [ base ])))
  && (disk_err (disk (J.Num "1.0") (J.arr [ base ])))
  && (disk_err (disk (J.int 256) (J.arr [ base ])))
  && (disk_err (disk (J.Num "0x1") (J.arr [ base ])))
  && (disk_err
        (J.obj
           [ ("schema_version", J.int 1); ("schema_version", J.int 1);
             ("connectors", J.arr []) ]))
  && (disk_err (J.obj [ ("schema_version", J.int 1) ]))
  && (disk_err (disk (J.int 1) (J.arr [ drop "name" ])))
  && (disk_val (fun apps -> apps = [])
        (J.obj
           [ ("schema_version", J.int 1); ("connectors", J.arr []);
             ("future", J.int 1) ]))
  && (app_val
        (fun app ->
          match C.app_info_of_json (R.app_info_to_json app) with
          | Some decoded ->
              decoded.C.id = app.C.id
              && decoded.C.branding = app.C.branding
              && decoded.C.app_metadata = app.C.app_metadata
          | None -> false)
        (set "branding" branding |> set_on "appMetadata" metadata))
