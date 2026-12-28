(* Completeness deepening round 15 (overall round 14, appserver
   line): behavioral 1:1 transcription of the catalog and
   filesystem request surface.  Backend/long-tail-note Partial
   modules flipped here: app-server fs_watch and
   models_refresh_worker, app-server-protocol experimental_api,
   lib, precomputed_exports, rpc, protocol/v2/collaboration_mode,
   protocol/v2/experimental_feature, protocol/v2/fs and
   protocol/v2/mod (openai/codex 52baeae).  The catalog
   processor pagination/enablement rules, model-catalog routing
   decisions and fs processor admission/error mapping behind
   them are transcribed as pure decisions; live provider
   catalogs, config layers, the executor filesystem and the
   file watcher stay in COVERAGE.md.  Overlap registered only:
   ococ lib/json.ml shapes overlap in JSON framing; no ococ
   code linked or copied. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server/src/fs_watch.rs", 377);
    ("app-server/src/models_refresh_worker.rs", 73);
    ("app-server-protocol/src/experimental_api.rs", 195);
    ("app-server-protocol/src/lib.rs", 77);
    ("app-server-protocol/src/precomputed_exports.rs", 214);
    ("app-server-protocol/src/rpc.rs", 88);
    ("app-server-protocol/src/protocol/v2/collaboration_mode.rs", 45);
    ("app-server-protocol/src/protocol/v2/experimental_feature.rs", 112);
    ("app-server-protocol/src/protocol/v2/fs.rs", 260);
    ("app-server-protocol/src/protocol/v2/mod.rs", 97);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* ---------- rpc.rs ---------- *)

(* No true JSON-RPC 2.0: neither side sends or expects the
   "jsonrpc" field, although the version constant exists.
   Request ids are untagged string-or-integer; params/trace and
   error data are omitted when absent. *)
let jsonrpc_version = "2.0"
let jsonrpc_field_sent = false

type request_id = Id_string of string | Id_integer of int

let request_id_display = function
  | Id_string s -> s
  | Id_integer n -> string_of_int n

let request_id_json = function
  | Id_string s -> J.String s
  | Id_integer n -> J.int n

let rpc_request_fields ~has_params ~has_trace =
  [ "id"; "method" ]
  @ (if has_params then [ "params" ] else [])
  @ if has_trace then [ "trace" ] else []

let rpc_notification_fields ~has_params =
  "method" :: if has_params then [ "params" ] else []

let rpc_error_fields ~has_data =
  [ "code" ] @ (if has_data then [ "data" ] else []) @ [ "message" ]

(* Untagged message decode order: request, notification,
   response, error. *)
let rpc_message_decode_order =
  [ "request"; "notification"; "response"; "error" ]

(* ---------- experimental_api.rs ---------- *)

(* Experimental reason lookup: option/vec/map containers report
   the first present reason; the gate message is uniform. *)
let experimental_required_message reason =
  reason ^ " requires experimentalApi capability"

let experimental_reason_of_list reasons =
  List.find_opt Option.is_some reasons |> Option.join

let experimental_reason_of_option = function
  | None -> None
  | Some reason -> reason

type experimental_field = {
  field_type_name : string;
  field_name : string;
  field_reason : string;
}

(* Reason convention: <method> for method gates,
   <method>.<field> for field gates. *)
let experimental_field_reason ~method_ ~field =
  match field with
  | None -> method_
  | Some field -> method_ ^ "." ^ field

(* ---------- lib.rs / protocol/v2/mod.rs surface ---------- *)

(* The crate root re-exports rpc, experimental-api, precomputed
   export generators, protocol common/event-mapping/
   item-builders/live+history projection, the v1 legacy types,
   all of v2, schema-fixture IO and turn-metadata extraction;
   JsonSchema/TS derives are noop macros unless the schema
   features are on. *)
let lib_reexport_groups =
  [
    "rpc"; "experimentalApi"; "generateTs"; "generateJson";
    "generateInternalJsonSchema"; "protocolCommon";
    "eventMapping"; "itemBuilders"; "liveThreadProjection";
    "threadHistory"; "threadHistoryProjection"; "v1"; "v2";
    "schemaFixtures"; "turnMetadataExtractors";
  ]

let v2_module_count = 46

let v2_modules =
  [
    "shared"; "account"; "application"; "apps"; "attestation";
    "bedrock"; "browserUseConfig"; "collaborationMode";
    "commandExec"; "computerUseConfig"; "config"; "diagnostics";
    "environment"; "experimentalFeature"; "feedback"; "fs"; "gcp";
    "hook"; "item"; "mcp"; "memory"; "model"; "modelProvider";
    "modelProviderError"; "notification"; "permissions"; "plugin";
    "pluginSearch"; "process"; "project"; "realtime";
    "realtimeHistory"; "remoteControl"; "review"; "rollout";
    "thread"; "threadAttachment"; "threadData"; "threadList";
    "threadPrediction"; "threadSample"; "threadUsage"; "turn";
    "turnMetadata"; "userVerification"; "windowsSandbox";
  ]

(* ---------- precomputed_exports.rs ---------- *)

let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

let stable_exports_path =
  "schema/precomputed/app-server-exports-stable.json.zst"

let experimental_exports_path =
  "schema/precomputed/app-server-exports-experimental.json.zst"

(* GenerateTsOptions defaults: indices, headers and prettier
   on, experimental off.  The experimental flag selects the
   export bundle for both TS and JSON; the internal JSON
   schema always comes from the stable bundle. *)
type generate_ts_options = {
  generate_indices : bool;
  ensure_headers : bool;
  run_prettier : bool;
  experimental_api : bool;
}

let default_generate_ts_options =
  {
    generate_indices = true;
    ensure_headers = true;
    run_prettier = true;
    experimental_api = false;
  }

let export_set_of_experimental = function
  | true -> `Experimental
  | false -> `Stable

let internal_schema_export_set = `Stable

(* Index files are skipped without generate_indices; headers
   are stripped only when ensure_headers is off and the file
   is not an index.  Prettier runs only when requested, a
   binary is given, and files were written; trailing
   whitespace is always trimmed afterwards. *)
let ts_export_written ~is_index ~options =
  (not is_index) || options.generate_indices

let ts_export_strip_header ~is_index ~options =
  (not options.ensure_headers) && not is_index

let prettier_runs ~options ~has_prettier ~written_count =
  options.run_prettier && has_prettier && written_count > 0

(* Export paths must be non-empty and every component normal:
   no absolute, parent, current-dir or root components. *)
let validated_export_path path =
  if path = "" then
    Error ("invalid precomputed export path: " ^ path)
  else
    let parts = String.split_on_char '/' path in
    if
      List.exists
        (fun part -> part = "" || part = "." || part = "..")
        parts
      || starts_with "/" path
    then Error ("invalid precomputed export path: " ^ path)
    else Ok path

(* Trailing spaces/tabs are trimmed per line, preserving the
   final newline shape. *)
let trim_trailing_line_whitespace content =
  let trim_end s =
    let rec last i =
      if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then
        last (i - 1)
      else i
    in
    String.sub s 0 (last (String.length s))
  in
  let lines = String.split_on_char '\n' content in
  String.concat "\n" (List.map trim_end lines)

(* ---------- catalog pagination (shared) ---------- *)

(* Model/feature/profile lists share offset-cursor pagination:
   limit defaults to the total, clamps to at least 1 (a zero
   limit cannot return a non-advancing page) and at most the
   total; a non-numeric cursor is invalid, a cursor past the
   total names both numbers; next_cursor is the end offset
   while more remain.  An empty model list short-circuits
   before cursor parsing. *)
type page = { page_start : int; page_end : int; next_cursor : string option }

let paginate ~total ~limit ~cursor ~total_noun =
  let effective_limit =
    let requested = Option.value limit ~default:total in
    min total (max 1 requested)
  in
  match cursor with
  | Some cursor when int_of_string_opt cursor = None ->
      Error ("invalid cursor: " ^ cursor)
  | _ ->
      let start =
        match cursor with
        | Some cursor -> int_of_string cursor
        | None -> 0
      in
      if start > total then
        Error
          (Printf.sprintf "cursor %d exceeds total %s %d" start
             total_noun total)
      else
        let page_end = min total (start + effective_limit) in
        Ok
          {
            page_start = start;
            page_end;
            next_cursor =
              (if page_end < total then
                 Some (string_of_int page_end)
               else None);
          }

let model_page ~total ~limit ~cursor =
  if total = 0 then
    Ok { page_start = 0; page_end = 0; next_cursor = None }
  else paginate ~total ~limit ~cursor ~total_noun:"models"

let feature_page ~total ~limit ~cursor =
  paginate ~total ~limit ~cursor ~total_noun:"feature flags"

let profile_page ~total ~limit ~cursor =
  paginate ~total ~limit ~cursor ~total_noun:"permission profiles"

(* ---------- model catalog routing ---------- *)

(* Hidden models are excluded unless include_hidden; the
   selection default is marked by priority before any display
   reordering. *)
let supported_models models ~include_hidden =
  List.filter
    (fun (_slug, hidden) -> include_hidden || not hidden)
    models

(* Catalog order is the display order only for the first-party
   provider with backend routes or a catalog URL and an
   all-provider-origin catalog; otherwise priority order
   stands. *)
let use_catalog_order ~provider_id ~supports_backend_routes
    ~has_catalog_url ~all_provider_origin =
  provider_id = "openai"
  && (supports_backend_routes || has_catalog_url)
  && all_provider_origin

let order_by_catalog_positions presets positions =
  List.sort
    (fun a b ->
      compare
        (List.assoc_opt a positions |> Option.value ~default:max_int)
        (List.assoc_opt b positions |> Option.value ~default:max_int))
    presets

(* A named provider reuses the active catalog only when it is
   fresh and serves that provider; otherwise a temporary
   manager is built so the named catalog never replaces the
   default provider's disk cache.  A failed reload does not
   block resolving the explicit provider. *)
let named_provider_route ~needs_reload ~active_provider_id
    ~provider_id ~reload_ok ~reloaded_provider_id =
  if not needs_reload then
    if active_provider_id = provider_id then `Reuse_active
    else `Temporary_manager
  else if not reload_ok then `Temporary_manager
  else if reloaded_provider_id = Some provider_id then `Reuse_active
  else `Temporary_manager

(* Reload replaces the models manager only when provider id,
   provider definition, catalog file, runtime-agent-instances
   or runtime auth mode changed; a defaults fallback keeps
   needs_reload set so it cannot pin the provider.  Account
   invalidation reloads only the current provider; connecting
   invalidates only when a catalog file is configured. *)
let catalog_manager_replaced ~provider_id_changed
    ~provider_changed ~catalog_changed ~runtime_instances_changed
    ~auth_mode_changed =
  provider_id_changed || provider_changed || catalog_changed
  || runtime_instances_changed || auth_mode_changed

let catalog_needs_reload_after ~used_defaults = used_defaults

let invalidate_if_current ~current_provider_id ~provider_id =
  current_provider_id = provider_id

let connection_initialized_invalidates ~has_model_catalog =
  has_model_catalog

(* Gateway auth failure: when provider settings changed under
   the request, the restart wording wins over the auth error;
   an explicit selection need not match the current default. *)
let gateway_auth_failure ~definition_changed ~explicit_provider
    ~default_changed ~auth_error =
  if
    definition_changed
    || ((not explicit_provider) && default_changed)
  then
    "Model provider settings changed. Restart Codex to apply \
     them, then retry fetching the model list"
  else auth_error

(* The provider policy gate runs even for a warm catalog, and
   before credential refresh contacts the gateway. *)
let catalog_policy_checked ~warm = ignore warm; true

(* ---------- models_refresh_worker.rs ---------- *)

let models_refresh_interval_secs = (4 * 60) + 30

(* The worker refreshes immediately, then every interval,
   under the maintenance lookup purpose with the online
   strategy; it stops on shutdown/drop or when the catalog is
   gone, and a blocked refresh logs only the error kind --
   parser diagnostics can carry provider credentials.  Only
   the online strategy also refreshes retained originator
   catalogs; picker RPCs never wait on other originators. *)
let refresh_worker_step ~cancelled ~catalog_alive =
  if cancelled || not catalog_alive then `Stop else `Refresh

let refresh_log_includes_error_detail = false
let refresh_purpose = "maintenance"
let refresh_strategy = "online"

let originator_catalogs_refreshed = function
  | "online" -> true
  | _ -> false

(* ---------- experimental features ---------- *)

let feature_stage_wire = function
  | `Beta -> "beta"
  | `Under_development -> "underDevelopment"
  | `Stable -> "stable"
  | `Deprecated -> "deprecated"
  | `Removed -> "removed"

(* Only beta features carry display name/description/
   announcement; every other stage reports them null.  Names
   restrict the catalog before pagination and unknown names
   are ignored; audience policy filters first. *)
let feature_display_fields ~stage =
  match stage with `Beta -> `Present | _ -> `Null

let feature_included ~audience_allowed ~names ~name =
  audience_allowed
  && (match names with None -> true | Some names -> List.mem name names)

(* Compact pages move rows to states (data empty): a row with
   any display field stays a full record, otherwise it is the
   [name, stage, enabled, defaultEnabled] tuple; states is
   omitted for regular or empty pages. *)
let compact_feature_row ~has_display =
  if has_display then `Full else `State_tuple

let feature_states_serialized ~compact ~page_empty =
  compact && not page_empty

let feature_list_thread_error = function
  | `Invalid_id err -> "invalid thread id: " ^ err
  | `Not_found id -> "thread not found: " ^ id

(* Enablement set: only canonical, supported keys survive
   (invalid keys are logged and ignored); an empty remainder
   is a no-op success; config validates before overrides are
   stored so a rejected write can be retried; only named
   features update and user config is not overridden -- the
   runtime layer applies on top for global and thread reads.
   Reload scope is all when something changed, unapplied
   otherwise, and failed threads retry alone. *)
let enablement_filter entries ~is_canonical ~is_supported =
  List.partition
    (fun (key, _) -> is_canonical key && is_supported key)
    entries

let enablement_noop entries = entries = []

let enablement_reload_scope ~changed =
  if changed then `All else `Unapplied

let background_migration_starts ~requested ~already_enabled
    ~now_enabled =
  requested && (not already_enabled) && now_enabled

let saved_accounts_enabled ~requested ~feature_enabled =
  requested && feature_enabled

(* ---------- permission profiles / collaboration modes ---------- *)

(* Profile summaries carry id/description/allowed; roots
   resolve against the requested cwd, project profiles are
   discovered without becoming the default selection. *)
let permission_profile_fields = [ "id"; "description"; "allowed" ]

(* Collaboration presets: reasoning_effort is snake_case on
   the wire (unlike the camelCase struct) and double-optional
   -- absent, null and a value are three distinct states. *)
let collaboration_mask_fields =
  [ "name"; "mode"; "model"; "reasoning_effort" ]

let collaboration_reasoning_serialized = function
  | None -> `Absent
  | Some None -> `Null
  | Some (Some effort) -> `Value effort

(* ---------- protocol/v2/fs.rs wire ---------- *)

(* Absolute paths everywhere; recursive/force default true;
   copy recursive defaults false and is omitted when false;
   metadata size is present only for regular files (older
   servers omit it) and timestamps fall back to 0; directory
   entries are bare child names; unique-directory claims try
   -2..-100 then UUID suffixes with at most 16 children and a
   218-byte final component. *)
let fs_create_directory_recursive = function
  | None -> true
  | Some value -> value

let fs_remove_defaults ~recursive ~force =
  ( Option.value recursive ~default:true,
    Option.value force ~default:true )

let fs_copy_recursive_serialized recursive = recursive

let fs_metadata_size ~is_file ~size =
  if is_file then Some size else None

let fs_metadata_time = function None -> 0 | Some ms -> ms

let unique_directory_bounds =
  (218, 16, 2, 100) (* final bytes, children, first suffix, last *)

let fs_methods =
  [
    "fs/readFile"; "fs/writeFile"; "fs/createDirectory";
    "fs/createUniqueDirectory"; "fs/getMetadata";
    "fs/readDirectory"; "fs/remove"; "fs/copy"; "fs/watch";
    "fs/unwatch";
  ]

(* ---------- fs processor admission ---------- *)

(* Every fs method needs the local environment; without it the
   error is internal, never a silent fallback.  Relative paths
   are rejected by the absolute-path type before dispatch.
   Write decodes base64 first, with the method named in the
   error.  InvalidInput maps to invalid-request, other IO
   errors to internal. *)
let fs_local_environment_error = "local filesystem is not configured"

let fs_path_absolute path = starts_with "/" path

let fs_write_base64_error detail =
  "fs/writeFile requires valid base64 dataBase64: " ^ detail

let fs_error_kind = function
  | `Invalid_input -> `Invalid_request
  | _ -> `Internal

(* Standard-alphabet base64 validation for write payloads:
   padded, length a multiple of four. *)
let valid_base64 s =
  let len = String.length s in
  let is_alphabet = function
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '+' | '/' -> true
    | _ -> false
  in
  len mod 4 = 0
  &&
  let padding =
    if len >= 2 && s.[len - 1] = '=' && s.[len - 2] = '=' then 2
    else if len >= 1 && s.[len - 1] = '=' then 1
    else 0
  in
  let rec go i =
    i >= len - padding || (is_alphabet s.[i] && go (i + 1))
  in
  go 0

(* Copy admission (executor semantics): a directory copy
   requires recursive, copying into a descendant is rejected,
   a standalone special file (fifo) is rejected while unknown
   special files inside a recursive copy are ignored, and
   symlinks are preserved rather than followed. *)
let fs_copy_admission ~source_kind ~recursive ~into_descendant =
  if into_descendant then `Reject_descendant
  else
    match source_kind with
    | `Directory when not recursive -> `Reject_needs_recursive
    | `Special -> `Reject_special
    | _ -> `Copy

let fs_copy_child_action = function
  | `Symlink -> `Preserve_link
  | `Special -> `Ignore
  | _ -> `Copy

(* ---------- fs_watch.rs ---------- *)

let fs_changed_debounce_ms = 200

(* Watches are keyed by (connection, watchId): a duplicate id
   on the same connection is invalid, the same id on another
   connection is independent, unwatch from a foreign
   connection is a no-op, and connection close removes only
   that connection's watches.  Registration is non-recursive;
   a watcher construction failure falls back to a noop core
   watcher.  Missing file targets may be watched. *)
type watch_key = { watch_connection : int; watch_id : string }

let watch_register keys key =
  if List.mem key keys then
    Error ("watchId already exists: " ^ key.watch_id)
  else Ok (key :: keys)

let watch_unregister keys key =
  List.filter (fun existing -> existing <> key) keys

let watch_connection_closed keys connection =
  List.filter
    (fun key -> key.watch_connection <> connection)
    keys

let watch_recursive = false
let watch_missing_target_allowed = true
let watch_fallback_on_error = `Noop_watcher

(* Changed paths join the watch root, sort, and notify only
   when non-empty, debounced; unwatch waits for the task to
   die so no notification lands after the response, and
   termination wins over a pending event. *)
let watch_changed_paths ~root paths =
  List.sort String.compare
    (List.map (fun path -> root ^ "/" ^ path) paths)

let watch_notify paths = paths <> []
let watch_terminate_wins = true
let unwatch_waits_for_task = true
