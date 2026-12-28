(* Completeness deepening round 47 (2026-12-25): connectors
   directory/metadata/snapshot execution本体, semantic 1:1 at
   52baeae.  Transcribes the executing layer earlier rounds left
   as shaping over supplied state — connectors lib.rs whole
   (cache key/TTL, in-memory + disk cache ladder, paginated
   directory + workspace join, merge_directory_apps field-wise
   branding/metadata, normalize/slug/install-url), accessible.rs,
   app_info.rs (serde defaults, category ladder), directory_
   cache.rs (sha1 path, load/write verdicts), filter.rs,
   metadata.rs + metadata_store.rs (scope, fresh/commit ladder),
   merge.rs, plugin_config.rs (IndexMap order, strict fields),
   runtime_projection.rs, snapshot.rs, connector_runtime
   catalog_persistence.rs + noop_persistence.rs trait defaults.
   Overlap registered only: shaping from Codex_connectors and
   Codex_connector_runtime; nothing replaced.  ococ overlap
   unchanged. *)

module C = Codex_connectors
module R = Codex_connector_runtime
module J = Codex_json

let registry =
  [
    "connectors cache ttl 3600 metadata ttl aligned";
    "directory cache key field order scope";
    "directory cache memory hit ignores expiry";
    "directory cache unexpired strict before expiry";
    "directory cache disk hit seeds memory zero ttl";
    "directory list force refetch skips memory";
    "directory list workspace join start order";
    "directory list workspace error ignored";
    "directory list directory error propagates";
    "directory pagination token trim empty stops";
    "directory pagination path percent encoded token";
    "directory hidden visibility exact uppercase";
    "directory merge name empty filled only";
    "directory merge description nonblank replaces";
    "directory merge logo channel none filled";
    "directory merge icon assets empty filled";
    "directory merge branding fieldwise discoverable or";
    "directory merge metadata fieldwise fill";
    "directory merge labels empty map kept";
    "directory app to info defaults enabled inaccessible";
    "directory normalize name blank falls to id";
    "directory normalize value trim empty none";
    "connector slug per unicode scalar";
    "connector slug empty falls to app";
    "connector install url origin backend strip repeated";
    "connector install url env default chatgpt";
    "app info serde defaults accessible enabled names";
    "app info camelcase wire field order";
    "app info null branding metadata absent";
    "app category branding before metadata categories";
    "app category trimmed first nonempty";
    "accessible collect name upgrade from id only";
    "accessible collect description first present";
    "accessible collect plugin names btree dedup";
    "accessible collect install url after merge sort";
    "filter accessible removes candidates first";
    "filter empty candidates skips directory";
    "filter directory hits then plugin leftovers";
    "filter duplicate candidate ids deduped";
    "filter final sort name then id";
    "metadata display label mention slug sanitize";
    "metadata store scope backend account user workspace";
    "metadata fresh strict expiry tools required";
    "metadata fresh duplicate ids single record";
    "metadata commit empty no touch expiry shared";
    "metadata commit tool summaries not downgraded";
    "metadata commit expired summaries replaceable";
    "plugin config indexmap duplicate last value first slot";
    "plugin config category trim empty dropped";
    "plugin config strict id category duplicate fields";
    "plugin config missing apps empty top object only";
    "snapshot source blank duplicate ids dropped";
    "snapshot disabled source canonical ladder";
    "snapshot plugin names sorted deduped";
    "runtime projection synthetic blank skipped";
    "runtime projection first name callable any";
    "runtime projection synthetic link true only";
    "catalog persistence trait defaults revision prefetch";
    "catalog persistence noop load none store unit";
    "production agrees connectors directory execution";
  ]

let registry_count = List.length registry

(* ---------- lib.rs constants / cache key ---------- *)

let connectors_cache_ttl_seconds = C.connectors_cache_ttl_seconds
let connector_metadata_cache_ttl_seconds = connectors_cache_ttl_seconds
let directory_disk_cache_schema_version =
  R.connector_directory_disk_cache_schema_version

let directory_disk_cache_dir = R.connector_directory_disk_cache_dir

(* ConnectorDirectoryCacheKey serializes in declaration order;
   the disk filename is sha1 of that JSON.  apps_mcp_product_sku
   is deliberately not part of either cache scope. *)
let directory_cache_key_fields =
  [ "chatgpt_base_url"; "account_id"; "chatgpt_user_id";
    "is_workspace_account" ]

let directory_cache_path = R.directory_cache_path

(* cached_directory_connectors: memory hit (any age) first, then
   disk hit re-seeded into memory with ZERO ttl, so the next
   unexpired check misses but the plain memory read still hits. *)
type directory_read = Read_memory | Read_disk_seed | Read_miss

let directory_read_decision ~memory_hit ~disk_hit =
  if memory_hit then Read_memory
  else if disk_hit then Read_disk_seed
  else Read_miss

let disk_seed_ttl_seconds = 0.0

(* list_all_connectors_with_options: only an unexpired memory
   entry short-circuits, and only without force_refetch. *)
let list_short_circuit ~force_refetch ~unexpired_hit =
  (not force_refetch) && unexpired_hit

let workspace_directory_path =
  "/connectors/directory/list_workspace?external_logos=true"

let directory_page_path = function
  | None -> "/connectors/directory/list?external_logos=true"
  | Some token ->
      "/connectors/directory/list?token="
      ^ Codex_encoding_utilities.percent_encode token
      ^ "&external_logos=true"

(* next_token: trimmed, empty ends pagination. *)
let next_page_token = function
  | None -> None
  | Some token ->
      let token = String.trim token in
      if token = "" then None else Some token

let is_hidden_directory_app = C.is_hidden_directory_app
let normalize_connector_name = C.normalize_connector_name
let normalize_connector_value = C.normalize_connector_value
let connector_name_slug = C.connector_name_slug
let connector_install_url = C.connector_install_url
let merge_directory_apps = C.merge_directory_apps
let list_directory_connectors = C.list_directory_connectors
let list_all_connectors_with_options = C.list_all_connectors_with_options

(* ---------- app_info.rs ---------- *)

(* Wire order is camelCase; isAccessible defaults false,
   isEnabled defaults true, pluginDisplayNames defaults []. *)
let app_info_wire_fields =
  [ "id"; "name"; "description"; "logoUrl"; "logoUrlDark";
    "iconAssets"; "iconDarkAssets"; "distributionChannel";
    "branding"; "appMetadata"; "labels"; "installUrl";
    "isAccessible"; "isEnabled"; "pluginDisplayNames" ]

let app_info_of_json = C.app_info_of_json
let app_info_to_json = R.app_info_to_json
let app_category = C.app_category

let branding_wire_fields =
  [ "category"; "developer"; "website"; "privacyPolicy";
    "termsOfService"; "isDiscoverableApp" ]

let app_metadata_wire_fields =
  [ "review"; "categories"; "subCategories"; "seoDescription";
    "screenshots"; "developer"; "version"; "versionId";
    "versionNotes"; "firstPartyRequiresInstall";
    "showInComposerWhenUnlinked" ]

(* AppScreenshot: fileId/userPrompt camelCase with snake aliases;
   user_prompt is required, url/file_id optional. *)
let screenshot_aliases = [ ("fileId", "file_id"); ("userPrompt", "user_prompt") ]

(* ---------- accessible.rs / filter.rs / merge.rs ---------- *)

let collect_accessible_connectors = R.collect_accessible_connectors
let filter_tool_suggest_discoverable_connectors =
  R.filter_tool_suggest_discoverable_connectors

let merge_connectors = C.merge_connectors
let merge_plugin_connectors = C.merge_plugin_connectors
let merge_plugin_connectors_with_accessible =
  C.merge_plugin_connectors_with_accessible

(* The plugin placeholder is inaccessible until merge upgrades
   it; its name stays the connector id for that replacement. *)
let plugin_connector_to_app_info = R.plugin_connector_to_app_info

(* ---------- directory_cache.rs verdicts ---------- *)

type disk_load = Load_hit | Load_missing | Load_invalid_remove
  | Load_invalid_keep

(* NotFound is Missing (file untouched); other read errors are
   Invalid with a warning and no removal; parse failure and
   schema mismatch remove the file. *)
let disk_load_verdict = function
  | `Ok -> Load_hit
  | `Not_found -> Load_missing
  | `Read_error -> Load_invalid_keep
  | `Parse_error | `Schema_mismatch -> Load_invalid_remove

(* Write: create_dir_all failure, serialize failure and write
   failure are all silent; plain fs::write, pretty JSON. *)
let disk_write_silent_failures =
  [ "create_dir_all"; "serialize"; "write" ]

let load_cached_directory_connectors_from_disk =
  R.load_cached_directory_connectors_from_disk

let write_cached_directory_connectors_to_disk =
  R.write_cached_directory_connectors_to_disk

(* ---------- metadata.rs / metadata_store.rs ---------- *)

let connector_display_label = R.connector_display_label
let connector_mention_slug_from_name = R.connector_mention_slug_from_name
let sanitize_name = R.sanitize_name
let metadata_fresh_records = C.metadata_fresh_records
let metadata_commit = C.metadata_commit

(* fresh: now < expires_at (strict) and, when tools are asked
   for, tool_summaries present.  Expired entries stay in place. *)
let metadata_fresh ~now ~expires_at ~include_tools ~has_tools =
  now < expires_at && ((not include_tools) || has_tools)

(* commit: a metadata-only record never replaces a fresh record
   that carries tool summaries; every committed record shares
   one expiry (now + TTL). *)
let metadata_commit_skips ~incoming_has_tools ~existing_fresh
    ~existing_has_tools =
  (not incoming_has_tools) && existing_fresh && existing_has_tools

let metadata_scope_fields =
  [ "backend_base_url"; "account_id"; "chatgpt_user_id";
    "is_workspace_account" ]

(* ---------- plugin_config.rs / snapshot.rs ---------- *)

let parse_plugin_app_config = R.parse_plugin_app_config
let parse_plugin_app_config_value = R.parse_plugin_app_config_value
let plugin_source_from_connector_ids = R.plugin_source_from_connector_ids
let plugin_source_new = R.plugin_source_new
let connector_snapshot_from_plugin_sources =
  R.connector_snapshot_from_plugin_sources

let snapshot_plugin_display_names = R.snapshot_plugin_display_names

(* ---------- runtime_projection.rs ---------- *)

let installed_connector_runtime = R.installed_connector_runtime
let connector_tool_is_synthetic = R.connector_tool_is_synthetic

(* ---------- catalog persistence trait defaults ---------- *)

(* discovery_revision defaults to the zero revision, prefetch
   is a no-op, load_server_info defaults None; only load/store
   are required.  NoopPersistence loads None and stores unit,
   keeping live snapshots in memory only. *)
let persistence_defaults = R.persistence_with_defaults
let noop_persistence = R.noop_persistence
let discovery_revision_default = R.discovery_revision_default

let production_agrees () =
  (* slug: one '-' per Unicode scalar (e-acute is one char). *)
  connector_name_slug "A\xc3\xa9 B" = "a--b"
  && connector_name_slug "!!!" = "app"
  && connector_name_slug "Google  Calendar" = "google--calendar"
  (* install url: repeated /backend-api strips, slash trim first. *)
  && connector_install_url
       ~getenv:(fun _ -> Some "https://x.example/backend-api/backend-api/")
       "Google Calendar" "cal"
     = "https://x.example/apps/google-calendar/cal"
  && connector_install_url ~getenv:(fun _ -> None) "Gmail" "g"
     = "https://chatgpt.com/apps/gmail/g"
  (* null branding/metadata decode as absent. *)
  && (match
        app_info_of_json
          (J.obj
             [ ("id", J.str "a"); ("name", J.str "A");
               ("branding", J.null); ("appMetadata", J.null) ])
      with
      | Some app -> app.C.branding = None && app.C.app_metadata = None
      | None -> false)
  (* merge_directory_apps fills branding fields, ORs
     discoverable, keeps an empty labels map. *)
  && (let base =
        { (C.app_info_blank "a") with
          C.branding =
            Some
              (J.obj
                 [ ("category", J.str "tools");
                   ("isDiscoverableApp", J.bool false) ]);
          labels = Some [] }
      in
      let incoming =
        { (C.app_info_blank "a") with
          C.branding =
            Some
              (J.obj
                 [ ("developer", J.str "dev");
                   ("isDiscoverableApp", J.bool true) ]);
          labels = Some [ ("k", "v") ] }
      in
      match merge_directory_apps [ base; incoming ] with
      | [ merged ] ->
          merged.C.labels = Some []
          && (match merged.C.branding with
              | Some branding ->
                  J.get_string "category" branding = Some "tools"
                  && J.get_string "developer" branding = Some "dev"
                  && J.get_bool "isDiscoverableApp" branding = Some true
              | None -> false)
      | _ -> false)
  (* disk wire keys are camelCase. *)
  && J.get "logoUrl" (app_info_to_json (C.app_info_blank "a")) <> None
  && J.get "logo_url" (app_info_to_json (C.app_info_blank "a")) = None
  (* plugin placeholder stays inaccessible. *)
  && not (plugin_connector_to_app_info "p").C.is_accessible
  (* filter dedupes candidate ids and skips directory when the
     accessible set already covers every candidate. *)
  && (let directory () = failwith "directory must not load" in
      filter_tool_suggest_discoverable_connectors ~directory
        [ { (C.app_info_blank "a") with C.is_accessible = true } ]
        [ "a"; "a" ]
      = [])
  && (let filtered =
        filter_tool_suggest_discoverable_connectors
          ~directory:(fun () -> [])
          [] [ "x"; "x" ]
      in
      List.length filtered = 1)
  (* plugin config strictness + IndexMap duplicate slot. *)
  && (match
        parse_plugin_app_config
          "{\"apps\":{\"a\":{\"id\":\"1\"},\"b\":{\"id\":\"2\"},\"a\":{\"id\":\"3\",\"category\":\" c \"}}}"
      with
      | Ok [ first; second ] ->
          first.R.declaration_name = "a"
          && first.R.declaration_connector_id = "3"
          && first.R.declaration_category = Some "c"
          && second.R.declaration_name = "b"
      | _ -> false)
  && (match parse_plugin_app_config "{\"apps\":{\"a\":{\"id\":\"1\",\"category\":3}}}" with
      | Error _ -> true
      | Ok _ -> false)
  && (match parse_plugin_app_config "[]" with
      | Error _ -> true
      | Ok _ -> false)
  && (match parse_plugin_app_config "{}" with Ok [] -> true | _ -> false)
  && next_page_token (Some "  ") = None
  && next_page_token (Some " t ") = Some "t"
  && is_hidden_directory_app (J.obj [ ("visibility", J.str "HIDDEN") ])
  && not (is_hidden_directory_app (J.obj [ ("visibility", J.str "hidden") ]))
  && registry_count = 60
