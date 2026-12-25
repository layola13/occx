(* Provider connector runtime semantics.
   Scope (COVERAGE.md remaining long tail, item by item):
   1. Connectors runtime persistence bodies (connectors/src/
      connector_runtime/{mod,catalog_persistence,
      disk_persistence,noop_persistence}.rs): shared/private
      entries, live-catalog scopes, generation/ticket publish
      order, equal-tools version retention, model-scope and
      discovery-scope filtering, bounded atomic disk cache
      (schema 4/5 tools, schema 1 server info, 32MiB bound),
      noop backend, publish/write metrics.
   2. Connectors directory/policy bodies (connectors/src/
      {accessible,directory_cache,filter,plugin_config,
      snapshot,runtime_projection,app_tool_policy,metadata}.rs):
      accessible collection, directory disk cache, discoverable
      filtering with lazy directory load, plugin app config,
      plugin-source snapshot selection, runtime projection,
      app-tool policy precedence (managed > tool > link > app
      > default approval; destructive/open-world enablement),
      config overlay ordering and origin projection.
   Reuse (iron rule, copy-style): occx does not link
   ocaml_opencode_lib. JSON is Codex_json, SHA-1/SHA-256 are
   Codex_encoding_utilities (ococ mechanism copied in shape there), app
   records and slug/install-url are Codex_connectors, sending
   stays the sqrequest subprocess engine through
   Codex_transport / Codex_root_wiring / Codex_root_contract_bodies
   senders (unchanged). Embedded upstream constants are
   copied 1:1 (cache dirs, schema versions, metric names,
   wording); credential values live only in code where
   upstream embeds them and are never repeated in comments,
   logs or reports. Transcription only: no network, login
   or dialogue testing. *)
module J = Codex_json
module U = Codex_encoding_utilities
module C = Codex_connectors
module Cloud_wire = Codex_cloud_wire_tcp_tunnel
module Attachment_timing = Codex_attachment_diagnostics_timing
module Analytics_events = Codex_analytics_events_traces
module Statsig_boundary = Codex_statsig_native_boundary
module Analytics_otel = Codex_analytics_statsig_otel
module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter

let trim = String.trim
let starts_with = Analytics_events.starts_with

let hex_of_bytes s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter (fun c -> Printf.bprintf buf "%02x" (Char.code c)) s;
  Buffer.contents buf

(* connector_runtime/mod.rs sha1_hex; directory_cache.rs same. *)
let sha1_hex s = hex_of_bytes (U.sha1 s)
let sha256_hex s = hex_of_bytes (U.sha256 s)

(* connectors/src/lib.rs normalize_connector_value. *)
let normalize_connector_value = function
  | Some value ->
      let value = trim value in
      if value = "" then None else Some value
  | None -> None

(* metadata.rs sort_connectors_by_accessibility_and_name. *)
let sort_connectors_by_accessibility_and_name connectors =
  List.sort
    (fun (a : C.app_info) (b : C.app_info) ->
      match compare b.is_accessible a.is_accessible with
      | 0 -> (
          match String.compare a.name b.name with
          | 0 -> String.compare a.id b.id
          | n -> n)
      | n -> n)
    connectors

let dedup_sorted strings =
  List.sort_uniq String.compare strings

let starts_with_list prefix list =
  let rec go p l =
    match (p, l) with
    | [], _ -> true
    | _ :: _, [] -> false
    | x :: p', y :: l' -> x = y && go p' l'
  in
  go prefix list

(* ================================================================== *)
(* 1. Connector runtime identity, snapshot, persistence                *)
(* ================================================================== *)

(* ConnectorRuntimeContextKey: serde field order account_id,
   chatgpt_user_id, is_workspace_account. *)
type connector_runtime_context_key = {
  account_id : string option;
  chatgpt_user_id : string option;
  is_workspace_account : bool;
}

let context_key_personal account_id chatgpt_user_id =
  { account_id; chatgpt_user_id; is_workspace_account = false }

let context_key_workspace account_id chatgpt_user_id =
  { account_id; chatgpt_user_id; is_workspace_account = true }

(* connector_runtime_context_key(auth): workspace iff auth present
   and is_workspace_account; ids come from the auth either way. *)
let connector_runtime_context_key ~auth_present ~account_id
    ~chatgpt_user_id ~is_workspace_account =
  if auth_present && is_workspace_account then
    context_key_workspace account_id chatgpt_user_id
  else context_key_personal account_id chatgpt_user_id

let context_key_to_json key =
  J.obj
    [ ("account_id", Option.fold ~none:J.null ~some:J.str key.account_id);
      ( "chatgpt_user_id",
        Option.fold ~none:J.null ~some:J.str key.chatgpt_user_id );
      ("is_workspace_account", J.bool key.is_workspace_account) ]

type connector_runtime_identity = {
  codex_home : string;
  key : connector_runtime_context_key;
}

(* ConnectorRuntimeSnapshot<T>: tools raw in response order;
   generation/tools_version are serde-skipped. Payload equality
   decides version retention; here tools are JSON values and
   equality is structural, as serde payloads compare. *)
type connector_runtime_snapshot = {
  tools : J.t list;
  tool_list_meta : J.t option;
  discovery_scope : string list;
  model_scoped : bool;
  refreshed_at : float; (* SystemTime as epoch seconds *)
  generation : int; (* u64 *)
  tools_version : int; (* u64 *)
}

let snapshot_age ~now snapshot =
  (* age(): duration_since, unwrap_or_default on clock skew. *)
  let delta = now -. snapshot.refreshed_at in
  if delta < 0.0 then 0.0 else delta

(* AppsDiscoveryRevision([u8; 32]); default is all zero. *)
type apps_discovery_revision = string

let discovery_revision_default = String.make 32 '\000'

(* AppsMcpConfig: server config is config-track owned; the
   provider side carries the client_scope string verbatim. *)
type apps_mcp_config = { client_scope : string }

(* AppsCatalogPersistence trait as an injected record. Defaults:
   discovery_revision = Some default, prefetch = unit,
   load_server_info = None. load/store are required. *)
type apps_catalog_persistence = {
  discovery_revision :
    connector_runtime_identity -> apps_mcp_config option ->
    apps_discovery_revision option;
  prefetch :
    connector_runtime_identity -> apps_mcp_config option ->
    apps_discovery_revision -> unit;
  load :
    connector_runtime_identity -> apps_mcp_config option ->
    apps_discovery_revision -> connector_runtime_snapshot option;
  load_server_info :
    connector_runtime_identity -> apps_mcp_config option -> J.t option;
  store :
    connector_runtime_identity -> apps_mcp_config option ->
    apps_discovery_revision -> J.t -> connector_runtime_snapshot -> unit;
}

let persistence_with_defaults ~load ~store =
  { discovery_revision = (fun _ _ -> Some discovery_revision_default);
    prefetch = (fun _ _ _ -> ());
    load;
    load_server_info = (fun _ _ -> None);
    store }

(* noop_persistence.rs: load always None, store discards; the
   trait defaults supply revision/prefetch/server-info. *)
let noop_persistence =
  persistence_with_defaults ~load:(fun _ _ _ -> None)
    ~store:(fun _ _ _ _ _ -> ())

(* ---- disk_persistence.rs ---- *)

let mcp_tools_cache_write_duration_metric =
  "codex.mcp.tools.cache_write.duration_ms"

let mcp_tools_cache_publish_duration_metric =
  "codex.mcp.tools.cache_publish.duration_ms"

let codex_apps_tools_cache_dir = "cache/codex_apps_tools"
let codex_apps_tools_cache_schema_version = 4
(* Earlier clients treat any readable snapshot as an
   account-wide startup catalog, hence model-scoped is 5. *)
let model_scoped_tools_cache_schema_version = 5
let codex_apps_server_info_cache_dir = "cache/codex_apps_server_info"
let codex_apps_server_info_cache_schema_version = 1
let codex_apps_tools_cache_max_bytes = 32 * 1024 * 1024

let join_path dir name =
  if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

(* cache_path_in: codex_home stays out of the filename hash so
   non-UTF-8 Unix paths cannot collapse distinct auth keys;
   identity JSON serializes with unwrap_or_default. *)
let cache_path_in identity cache_dir =
  let identity_json = J.to_string (context_key_to_json identity.key) in
  join_path (join_path identity.codex_home cache_dir)
    (sha1_hex identity_json ^ ".json")

let tools_cache_path identity =
  cache_path_in identity codex_apps_tools_cache_dir

let server_info_cache_path identity =
  cache_path_in identity codex_apps_server_info_cache_dir

(* connector_runtime_cache_path(codex_home, auth). *)
let connector_runtime_cache_path ~codex_home ~auth_present ~account_id
    ~chatgpt_user_id ~is_workspace_account =
  tools_cache_path
    { codex_home;
      key =
        connector_runtime_context_key ~auth_present ~account_id
          ~chatgpt_user_id ~is_workspace_account }

(* read_bounded_cache_file: stat bound first, then take(max+1)
   so a file growing during the read is also rejected; mtime
   falls back to UNIX_EPOCH. Error wording verbatim. *)
let read_bounded_cache_file path =
  let open_result =
    try Ok (Unix.openfile path [ Unix.O_RDONLY ] 0)
    with Unix.Unix_error _ ->
      Error (Printf.sprintf "failed to open cache `%s`" path)
  in
  match open_result with
  | Error _ as e -> e
  | Ok fd -> (
      let finish result =
        (try Unix.close fd with Unix.Unix_error _ -> ());
        result
      in
      match (try Ok (Unix.fstat fd) with Unix.Unix_error _ -> Error ()) with
      | Error () ->
          finish (Error (Printf.sprintf "failed to stat cache `%s`" path))
      | Ok stat ->
          let len = stat.Unix.st_size in
          if len > codex_apps_tools_cache_max_bytes then
            finish
              (Error
                 (Printf.sprintf
                    "cache `%s` is %d bytes, exceeding the %d byte limit"
                    path len codex_apps_tools_cache_max_bytes))
          else
            let cap = codex_apps_tools_cache_max_bytes + 1 in
            let buf = Buffer.create (min len cap) in
            let chunk = Bytes.create 65536 in
            let rec read_more () =
              if Buffer.length buf > codex_apps_tools_cache_max_bytes then
                ()
              else
                let want =
                  min (Bytes.length chunk) (cap - Buffer.length buf)
                in
                if want <= 0 then ()
                else
                  match Unix.read fd chunk 0 want with
                  | 0 -> ()
                  | n ->
                      Buffer.add_subbytes buf chunk 0 n;
                      read_more ()
            in
            match (try Ok (read_more ()) with Unix.Unix_error _ -> Error ()) with
            | Error () ->
                finish
                  (Error (Printf.sprintf "failed to read cache `%s`" path))
            | Ok () ->
                let bytes = Buffer.contents buf in
                if String.length bytes > codex_apps_tools_cache_max_bytes
                then
                  finish
                    (Error
                       (Printf.sprintf
                          "cache `%s` grew beyond the %d byte limit while \
                           reading"
                          path codex_apps_tools_cache_max_bytes))
                else finish (Ok (bytes, stat.Unix.st_mtime)))

(* CodexAppsToolsDiskCache serde shape: tool_list_meta first
   (default, skip-none), discovery_scope default, then
   schema_version, tools. Pretty-printed on write. *)
let tools_disk_cache_to_json snapshot =
  let fields =
    (match snapshot.tool_list_meta with
     | Some meta -> [ ("tool_list_meta", meta) ]
     | None -> [])
    @ [ ("discovery_scope", J.arr (List.map J.str snapshot.discovery_scope));
        ( "schema_version",
          J.int
            (if snapshot.model_scoped then
               model_scoped_tools_cache_schema_version
             else codex_apps_tools_cache_schema_version) );
        ("tools", J.arr snapshot.tools) ]
  in
  J.obj fields

(* Strict serde derive decode: known fields may not repeat,
   schema_version is u8, tools is required, discovery_scope
   defaults only when absent and must be a string array,
   tool_list_meta is Option (null is None); unknown fields
   are ignored, as serde does without deny_unknown_fields. *)
let strict_fields json known =
  match json with
  | J.Obj fields ->
      if
        List.exists
          (fun key ->
            List.length (List.filter (fun (k, _) -> k = key) fields) > 1)
          known
      then None
      else Some fields
  | _ -> None

(* serde_json u8: plain decimal integer grammar only, no sign,
   fraction, exponent, hex/underscore spellings or leading
   zeros, and within 0..=255. *)
let u8_of_json = function
  | Some (J.Num text) ->
      let digits =
        text <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') text
        && (String.length text = 1 || text.[0] <> '0')
      in
      if not digits then None
      else (
        match int_of_string_opt text with
        | Some value when value <= 255 -> Some value
        | _ -> None)
  | _ -> None

let tools_disk_cache_of_json ~modified_at json =
  match
    strict_fields json
      [ "tool_list_meta"; "discovery_scope"; "schema_version"; "tools" ]
  with
  | None -> None
  | Some _ -> (
      let discovery_scope =
        match J.get "discovery_scope" json with
        | None -> Some []
        | Some (J.Arr items) ->
            if List.for_all (fun item -> J.as_string item <> None) items
            then Some (List.filter_map J.as_string items)
            else None
        | Some _ -> None
      in
      match
        ( u8_of_json (J.get "schema_version" json),
          J.get_list "tools" json,
          discovery_scope )
      with
      | Some schema_version, Some tools, Some discovery_scope ->
          let model_scoped =
            schema_version = model_scoped_tools_cache_schema_version
          in
          if
            model_scoped
            || schema_version = codex_apps_tools_cache_schema_version
          then
            Some
              { tools;
                tool_list_meta =
                  (match J.get "tool_list_meta" json with
                   | None | Some J.Null -> None
                   | Some meta -> Some meta);
                discovery_scope;
                model_scoped;
                refreshed_at = modified_at;
                generation = 0;
                tools_version = 0 }
          else None
      | _ -> None)

(* load_cached_connector_runtime_for_identity: any failure is a
   miss (ok()? chains), never an error surface. *)
let load_cached_connector_runtime_for_identity identity =
  match read_bounded_cache_file (tools_cache_path identity) with
  | Error _ -> None
  | Ok (bytes, modified_at) -> (
      match J.of_string bytes with
      | Error _ -> None
      | Ok json -> tools_disk_cache_of_json ~modified_at json)

let server_info_disk_cache_to_json server_info =
  J.obj
    [ ("schema_version", J.int codex_apps_server_info_cache_schema_version);
      ("server_info", server_info) ]

let load_cached_server_info identity =
  match read_bounded_cache_file (server_info_cache_path identity) with
  | Error _ -> None
  | Ok (bytes, _) -> (
      match J.of_string bytes with
      | Error _ -> None
      | Ok json ->
          if
            strict_fields json [ "schema_version"; "server_info" ] <> None
            && u8_of_json (J.get "schema_version" json)
               = Some codex_apps_server_info_cache_schema_version
          then J.get "server_info" json
          else None)

(* write_codex_apps_cache_file: create parent dirs, write a
   NamedTempFile in the parent, persist (atomic rename) over
   the destination. Error wording verbatim. *)
let write_codex_apps_cache_file cache_path cache_name bytes =
  (* Path::parent: "/" and "" have none; "x.json" has the
     empty parent (create_dir_all("") succeeds upstream, the
     temp file in "" then fails); "/x.json" has "/". *)
  let parent =
    if cache_path = "" || String.for_all (fun c -> c = '/') cache_path
    then None
    else
      match String.rindex_opt cache_path '/' with
      | Some 0 -> Some "/"
      | Some i -> Some (String.sub cache_path 0 i)
      | None -> Some ""
  in
  match parent with
  | None ->
    Error
      (Printf.sprintf "Codex Apps %s cache path `%s` has no parent"
         cache_name cache_path)
  | Some parent ->
    let rec mkdir_all dir =
      if dir = "" || dir = "/" then Ok ()
      else if Sys.file_exists dir then Ok ()
      else
        match String.rindex_opt dir '/' with
        | Some i when i > 0 -> (
            match mkdir_all (String.sub dir 0 i) with
            | Error _ as e -> e
            | Ok () -> (
                try
                  Unix.mkdir dir 0o777;
                  Ok ()
                with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
                     | Unix.Unix_error _ -> Error ()))
        | _ -> (
            try
              Unix.mkdir dir 0o777;
              Ok ()
            with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
                 | Unix.Unix_error _ -> Error ())
    in
    match mkdir_all parent with
    | Error () ->
        Error
          (Printf.sprintf
             "failed to create Codex Apps %s cache directory `%s`"
             cache_name parent)
    | Ok () -> (
        let temp_path =
          if parent = "" then Error ()
          else
            try
              Ok (Filename.temp_file ~temp_dir:parent ".tmp" ".json")
            with Sys_error _ -> Error ()
        in
        match temp_path with
        | Error () ->
            Error
              (Printf.sprintf
                 "failed to create temporary Codex Apps %s cache in `%s`"
                 cache_name parent)
        | Ok temp_path -> (
            let written =
              try
                let oc = open_out_bin temp_path in
                output_string oc bytes;
                close_out oc;
                Ok ()
              with Sys_error _ -> Error ()
            in
            match written with
            | Error () ->
                (try Sys.remove temp_path with Sys_error _ -> ());
                Error
                  (Printf.sprintf
                     "failed to write temporary Codex Apps %s cache for `%s`"
                     cache_name cache_path)
            | Ok () -> (
                try
                  Unix.rename temp_path cache_path;
                  Ok ()
                with Unix.Unix_error (err, _, _) ->
                  (try Sys.remove temp_path with Sys_error _ -> ());
                  Error
                    (Printf.sprintf
                       "failed to atomically replace Codex Apps %s cache \
                        `%s`: %s"
                       cache_name cache_path (Unix.error_message err)))))

let write_cached_connector_runtime identity snapshot =
  (* serde_json::to_vec_pretty; context wording on failure. *)
  let bytes = J.to_string_pretty (tools_disk_cache_to_json snapshot) in
  write_codex_apps_cache_file (tools_cache_path identity) "runtime" bytes

let write_cached_server_info identity server_info =
  let bytes =
    J.to_string_pretty (server_info_disk_cache_to_json server_info)
  in
  write_codex_apps_cache_file (server_info_cache_path identity)
    "server info" bytes

(* persist_codex_apps_cache: tools first, then server info,
   each failure only warned; one duration metric tagged
   success iff both writes succeeded. Returns (warnings,
   metric) for the integrator's tracing/metrics sinks. *)
let persist_codex_apps_cache identity server_info snapshot =
  let warnings = ref [] in
  let tools_result = write_cached_connector_runtime identity snapshot in
  (match tools_result with
   | Error err ->
       warnings :=
         Printf.sprintf "failed to write connector runtime cache: %s" err
         :: !warnings
   | Ok () -> ());
  let server_info_result = write_cached_server_info identity server_info in
  (match server_info_result with
   | Error err ->
       warnings :=
         Printf.sprintf "failed to write Codex Apps server info cache: %s"
           err
         :: !warnings
   | Ok () -> ());
  let status =
    if tools_result = Ok () && server_info_result = Ok () then "success"
    else "failure"
  in
  ( List.rev !warnings,
    (mcp_tools_cache_write_duration_metric, [ ("status", status) ]) )

(* DiskPersistence backend record. *)
let disk_persistence =
  { discovery_revision = (fun _ _ -> Some discovery_revision_default);
    prefetch = (fun _ _ _ -> ());
    load =
      (fun identity _mcp _revision ->
        load_cached_connector_runtime_for_identity identity);
    load_server_info = (fun identity _mcp -> load_cached_server_info identity);
    store =
      (fun identity _mcp _revision server_info snapshot ->
        ignore (persist_codex_apps_cache identity server_info snapshot)) }

(* ================================================================== *)
(* 2. Connector runtime manager / entry / context                      *)
(* ================================================================== *)

(* CatalogProvider: scope parts verbatim; discovery_scope()
   hashes each part with sha1_hex for persistence. *)
type catalog_provider = {
  scope : string list;
  mutable updates : connector_runtime_snapshot option;
  mutable strong_count : int;
}

let catalog_discovery_scope catalog = List.map sha1_hex catalog.scope

type fetch_source = Startup | Hard_refresh

let fetch_source_as_str = function
  | Startup -> "startup"
  | Hard_refresh -> "hard_refresh"

type fetch_ticket = {
  ticket_revision : apps_discovery_revision option;
  ticket_generation : int;
  ticket_source : fetch_source;
}

(* SnapshotState: Empty | Initial(revision, shared load) |
   Live(snapshot). The shared load is memoized: readers share
   one load and its result, including a miss, until a live
   listing replaces it or the entry opts out of caching. *)
type snapshot_state =
  | State_empty
  | State_initial of
      apps_discovery_revision
      * (unit -> connector_runtime_snapshot option)
      * (unit -> connector_runtime_snapshot option option)
  | State_live of connector_runtime_snapshot

type connector_runtime_entry = {
  entry_identity : connector_runtime_identity;
  entry_mcp : apps_mcp_config option;
  entry_persistence : apps_catalog_persistence;
  mutable entry_snapshot : snapshot_state;
  mutable next_fetch_generation : int;
  mutable last_accepted_generation : int;
  live_catalogs : (string list, catalog_provider) Hashtbl.t;
}

(* ConnectorRuntimeEntry::new: revision None -> Empty with no
   prefetch; Some revision -> prefetch once at creation, then
   the shared initial load. load_initial additionally drops a
   snapshot whose first discovery-scope hash is not the MCP
   client_scope hash (private entries only). *)
let entry_create identity mcp persistence =
  let entry_snapshot =
    match persistence.discovery_revision identity mcp with
    | None -> State_empty
    | Some revision ->
        persistence.prefetch identity mcp revision;
        let memo = ref None in
        let load () =
          match !memo with
          | Some result -> result
          | None ->
              let result =
                match persistence.load identity mcp revision with
                | None -> None
                | Some snapshot -> (
                    match mcp with
                    | Some config
                      when (match snapshot.discovery_scope with
                            | first :: _ -> first
                            | [] -> "")
                           <> sha1_hex config.client_scope ->
                        None
                    | _ -> Some snapshot)
              in
              memo := Some result;
              result
        in
        (* peek never runs the load: Shared::peek is None
           until the future completes. *)
        State_initial (revision, load, fun () -> !memo)
  in
  { entry_identity = identity;
    entry_mcp = mcp;
    entry_persistence = persistence;
    entry_snapshot;
    next_fetch_generation = 0;
    last_accepted_generation = 0;
    live_catalogs = Hashtbl.create 4 }

let entry_live_snapshot entry =
  match entry.entry_snapshot with
  | State_live snapshot -> Some snapshot
  | State_empty | State_initial _ -> None

let entry_discovery_revision entry =
  entry.entry_persistence.discovery_revision entry.entry_identity
    entry.entry_mcp

(* Entry load_snapshot: Empty -> None, Live -> snapshot,
   Initial -> revision must still match before and after the
   shared load, and no live publication may have intervened;
   otherwise the live snapshot (if any) wins. [changed]
   models the watch channel having fired during the load. *)
let entry_load_snapshot entry ~changed_during_load =
  match entry.entry_snapshot with
  | State_empty -> None
  | State_live snapshot -> Some snapshot
  | State_initial (revision, load, _peek) ->
      if entry_discovery_revision entry <> Some revision then
        entry_live_snapshot entry
      else
        let cached = load () in
        if
          entry_discovery_revision entry = Some revision
          && not changed_during_load
        then cached
        else entry_live_snapshot entry

(* ConnectorRuntimeManager: entries None = private per
   connection; persistence None = disabled entirely. *)
type connector_runtime_manager = {
  manager_entries :
    (connector_runtime_identity, connector_runtime_entry) Hashtbl.t option;
  manager_persistence : apps_catalog_persistence option;
}

(* Default: shared entries + DiskPersistence. *)
let manager_default () =
  { manager_entries = Some (Hashtbl.create 4);
    manager_persistence = Some disk_persistence }

(* new_without_cache: shared entries + NoopPersistence. *)
let manager_without_cache () =
  { manager_entries = Some (Hashtbl.create 4);
    manager_persistence = Some noop_persistence }

(* without_shared_snapshot: no entries, no persistence. *)
let manager_without_shared_snapshot =
  { manager_entries = None; manager_persistence = None }

(* with_persistence: private entries, given backend. *)
let manager_with_persistence persistence =
  { manager_entries = None; manager_persistence = Some persistence }

let manager_shares_account_snapshot manager =
  Option.is_some manager.manager_entries

(* Compatibility name during the Core roll. *)
let manager_shares_snapshot = manager_shares_account_snapshot
let manager_is_enabled manager = Option.is_some manager.manager_persistence

type connector_runtime_context = {
  context_entry : connector_runtime_entry;
  mutable live_catalog : catalog_provider option;
  mutable discovery_model : string option;
}

(* with_live_scope: refines (appends to) the existing scope,
   never replaces; dead catalogs (strong_count 0) are pruned
   before lookup; an existing live catalog for the refined
   scope is reused. *)
let context_with_live_scope context scope =
  let scope_parts =
    (match context.live_catalog with
     | Some catalog -> catalog.scope
     | None -> [])
    @ [ scope ]
  in
  let dead =
    Hashtbl.fold
      (fun parts catalog acc ->
        if catalog.strong_count <= 0 then parts :: acc else acc)
      context.context_entry.live_catalogs []
  in
  List.iter (Hashtbl.remove context.context_entry.live_catalogs) dead;
  let catalog =
    match Hashtbl.find_opt context.context_entry.live_catalogs scope_parts with
    | Some catalog when catalog.strong_count > 0 -> catalog
    | _ ->
        let catalog =
          { scope = scope_parts; updates = None; strong_count = 0 }
        in
        Hashtbl.replace context.context_entry.live_catalogs scope_parts
          catalog;
        catalog
  in
  catalog.strong_count <- catalog.strong_count + 1;
  context.live_catalog <- Some catalog;
  context

(* with_discovery_model: records the model and refines scope
   with "model:{model}". *)
let context_with_discovery_model context model =
  context.discovery_model <- Some model;
  context_with_live_scope context ("model:" ^ model)

(* without_live_scope: detach; a private entry also drops an
   Initial state to Empty (opt-out of caching), a shared
   entry keeps it. *)
let context_without_live_scope context =
  context.live_catalog <- None;
  if context.context_entry.entry_mcp <> None then (
    match context.context_entry.entry_snapshot with
    | State_initial _ -> context.context_entry.entry_snapshot <- State_empty
    | State_empty | State_live _ -> ());
  context

let context_shares_account_snapshot context =
  context.context_entry.entry_mcp = None

(* Manager context(): disabled -> None; shared entries ignore
   the passed MCP config at entry creation (mcp None) but a
   client_scope still refines the live scope; private entries
   require the MCP config. *)
let manager_context manager identity mcp =
  match manager.manager_persistence with
  | None -> None
  | Some persistence ->
      let scope = Option.map (fun config -> config.client_scope) mcp in
      let entry =
        match manager.manager_entries with
        | Some entries -> (
            match Hashtbl.find_opt entries identity with
            | Some entry -> Some entry
            | None ->
                let entry = entry_create identity None persistence in
                Hashtbl.replace entries identity entry;
                Some entry)
        | None -> (
            match mcp with
            | None -> None
            | Some config ->
                Some (entry_create identity (Some config) persistence))
      in
      Option.map
        (fun entry ->
          let context =
            { context_entry = entry;
              live_catalog = None;
              discovery_model = None }
          in
          match scope with
          | Some scope -> context_with_live_scope context scope
          | None -> context)
        entry

(* published_catalog_snapshot / subscribe surface. *)
let context_published_catalog_snapshot context =
  Option.bind context.live_catalog (fun catalog -> catalog.updates)

(* has_current_tools: Empty false; Initial peeks the shared
   load (Some(Some _)) without running it; Live true. *)
let context_has_current_tools context =
  match context.context_entry.entry_snapshot with
  | State_empty -> false
  | State_initial (_, _load, peek) -> (
      match peek () with Some (Some _) -> true | _ -> false)
  | State_live _ -> true

(* begin_fetch: revision captured only when a live catalog
   exists or the entry is account-shared; generation is
   fetch_add(1)+1, so the first ticket is generation 1. *)
let context_begin_fetch context source =
  let entry = context.context_entry in
  let ticket_revision =
    if context.live_catalog <> None || context_shares_account_snapshot context
    then entry_discovery_revision entry
    else None
  in
  entry.next_fetch_generation <- entry.next_fetch_generation + 1;
  { ticket_revision;
    ticket_generation = entry.next_fetch_generation;
    ticket_source = source }

let context_cached_server_info context =
  context.context_entry.entry_persistence.load_server_info
    context.context_entry.entry_identity context.context_entry.entry_mcp

(* Context load_snapshot filtering, after the entry load:
   published live catalog wins first; then a model-scoped
   snapshot must match the client's model scoping exactly
   (live catalog present); then, when the snapshot is
   model-scoped or carries meta and its discovery scope does
   not start with the catalog scope, model-scoped is dropped
   entirely while meta is stripped from an unscoped one. *)
let context_load_snapshot context ~changed_during_load =
  let snapshot =
    entry_load_snapshot context.context_entry ~changed_during_load
  in
  match context_published_catalog_snapshot context with
  | Some published -> Some published
  | None -> (
      match snapshot with
      | None -> None
      | Some snapshot ->
          if
            context.live_catalog <> None
            && snapshot.model_scoped <> (context.discovery_model <> None)
          then None
          else
            match context.live_catalog with
            | Some catalog
              when (snapshot.model_scoped
                   || snapshot.tool_list_meta <> None)
                   && not
                        (starts_with_list (catalog_discovery_scope catalog)
                           snapshot.discovery_scope) ->
                if snapshot.model_scoped then None
                else Some { snapshot with tool_list_meta = None }
            | _ -> Some snapshot)

(* publish_runtime_if_newest_accepted_with: equal tools from a
   strictly older prior generation retain the prior storage
   and tools_version; the live catalog only moves forward;
   a ticket at or below last_accepted returns the existing
   live snapshot with a "stale" metric and no persist;
   otherwise state becomes Live, persist runs under the
   accepted-generation order, metric "published". *)
let context_publish context ticket server_info tools tool_list_meta ~now
    ~persist =
  let entry = context.context_entry in
  let prior = context_published_catalog_snapshot context in
  let tools, tools_version =
    match prior with
    | Some prior
      when prior.generation < ticket.ticket_generation
           && prior.tools = tools ->
        (prior.tools, prior.tools_version)
    | _ -> (tools, ticket.ticket_generation)
  in
  let snapshot =
    { tools;
      tool_list_meta;
      model_scoped = context.discovery_model <> None;
      discovery_scope =
        (match context.live_catalog with
         | Some catalog -> catalog_discovery_scope catalog
         | None -> []);
      refreshed_at = now;
      generation = ticket.ticket_generation;
      tools_version }
  in
  (match context.live_catalog with
   | Some catalog -> (
       match catalog.updates with
       | Some current when current.generation >= ticket.ticket_generation ->
           ()
       | _ -> catalog.updates <- Some snapshot)
   | None -> ());
  if
    ticket.ticket_generation <= entry.last_accepted_generation
  then
    match entry_live_snapshot entry with
    | Some live ->
        ( live,
          ( mcp_tools_cache_publish_duration_metric,
            [ ("source", fetch_source_as_str ticket.ticket_source);
              ("result", "stale") ] ) )
    | None ->
        entry.last_accepted_generation <- ticket.ticket_generation;
        entry.entry_snapshot <- State_live snapshot;
        persist ticket.ticket_revision server_info snapshot;
        ( snapshot,
          ( mcp_tools_cache_publish_duration_metric,
            [ ("source", fetch_source_as_str ticket.ticket_source);
              ("result", "published") ] ) )
  else (
    entry.last_accepted_generation <- ticket.ticket_generation;
    entry.entry_snapshot <- State_live snapshot;
    persist ticket.ticket_revision server_info snapshot;
    ( snapshot,
      ( mcp_tools_cache_publish_duration_metric,
        [ ("source", fetch_source_as_str ticket.ticket_source);
          ("result", "published") ] ) ))

(* publish_runtime_if_newest_accepted: persist submits to the
   backend only when the ticket captured a revision. *)
let context_publish_runtime context ticket server_info tools tool_list_meta
    ~now =
  context_publish context ticket server_info tools tool_list_meta ~now
    ~persist:(fun revision info snapshot ->
      match revision with
      | Some revision ->
          context.context_entry.entry_persistence.store
            context.context_entry.entry_identity
            context.context_entry.entry_mcp revision info snapshot
      | None -> ())

(* fetch_startup_tools decision order: no live catalog ->
   fetch under a Startup ticket, publish, return the exact
   tools/meta the server returned; with a catalog -> a peer
   publication observed while waiting for the startup lock
   skips the fetch, otherwise fetch+publish; the answer is
   the catalog snapshot, or the verbatim unavailable error.
   [peer_published] models updates.has_changed() at lock
   acquisition; [list] is the injected tools/list. *)
let context_fetch_startup_tools context server_info ~peer_published ~now
    ~list =
  match context.live_catalog with
  | None ->
      let ticket = context_begin_fetch context Startup in
      (match list () with
       | Error _ as e -> e
       | Ok (tools, meta) ->
           ignore
             (context_publish_runtime context ticket server_info tools meta
                ~now);
           Ok (tools, meta))
  | Some catalog ->
      let fetched =
        if peer_published then Ok ()
        else
          let ticket = context_begin_fetch context Startup in
          match list () with
          | Error _ as e -> e
          | Ok (tools, meta) ->
              ignore
                (context_publish_runtime context ticket server_info tools
                   meta ~now);
              Ok ()
      in
      (match fetched with
       | Error _ as e -> e
       | Ok () -> (
           match catalog.updates with
           | Some snapshot -> Ok (snapshot.tools, snapshot.tool_list_meta)
           | None -> Error "Apps tool catalog is unavailable after startup"))

(* Manager load_snapshot: context with no MCP, then load. *)
let manager_load_snapshot manager codex_home key =
  match
    manager_context manager { codex_home; key } None
  with
  | None -> None
  | Some context ->
      context_load_snapshot context ~changed_during_load:false

(* ================================================================== *)
(* 3. Accessible / plugin config / snapshot / filter / directory       *)
(* ================================================================== *)

(* accessible.rs collect_accessible_connectors. *)
type accessible_connector_tool = {
  tool_connector_id : string;
  tool_connector_name : string option;
  tool_connector_description : string option;
  tool_plugin_display_names : string list;
}

let collect_accessible_connectors tools =
  let table : (string, C.app_info * string list ref) Hashtbl.t =
    Hashtbl.create 8
  in
  let order = ref [] in
  List.iter
    (fun tool ->
      let connector_id = tool.tool_connector_id in
      let connector_name =
        Option.value
          (normalize_connector_value tool.tool_connector_name)
          ~default:connector_id
      in
      let connector_description =
        normalize_connector_value tool.tool_connector_description
      in
      match Hashtbl.find_opt table connector_id with
      | Some (existing, plugin_names) ->
          let existing =
            if existing.C.name = connector_id && connector_name <> connector_id
            then { existing with C.name = connector_name }
            else existing
          in
          let existing =
            if existing.C.description = None && connector_description <> None
            then { existing with C.description = connector_description }
            else existing
          in
          plugin_names := tool.tool_plugin_display_names @ !plugin_names;
          Hashtbl.replace table connector_id (existing, plugin_names)
      | None ->
          let app =
            { (C.app_info_blank connector_id) with
              C.name = connector_name;
              description = connector_description;
              is_accessible = true;
              is_enabled = true }
          in
          order := connector_id :: !order;
          Hashtbl.replace table connector_id
            (app, ref tool.tool_plugin_display_names))
    tools;
  let accessible =
    List.map
      (fun id ->
        let app, plugin_names = Hashtbl.find table id in
        { app with
          C.plugin_display_names = dedup_sorted !plugin_names;
          install_url =
            Some (C.connector_install_url app.C.name app.C.id) })
      !order
  in
  sort_connectors_by_accessibility_and_name accessible

(* plugin_config.rs: PluginAppFile { apps: IndexMap } camelCase,
   PluginAppConfig { id, category }; category trimmed, empty
   dropped. Declaration order is file order. *)
type app_declaration = {
  declaration_name : string;
  declaration_connector_id : string;
  declaration_category : string option;
}

let cleaned_category category =
  Option.bind category (fun category ->
      let category = trim category in
      if category = "" then None else Some category)

let parse_plugin_app_config_value json =
  match json with
  | J.Obj top -> (
      let apps_fields =
        List.filter (fun (name, _) -> name = "apps") top
      in
      match apps_fields with
      | [] -> Ok []
      | [ (_, J.Obj apps) ] ->
          (* IndexMap: a duplicate app name keeps its first
             position and takes the last value; serde rejects
             duplicate struct fields and non-string category. *)
          let apps =
            List.fold_left
              (fun acc (name, app) ->
                if List.mem_assoc name acc then
                  List.map
                    (fun (n, a) -> if n = name then (n, app) else (n, a))
                    acc
                else acc @ [ (name, app) ])
              [] apps
          in
          let declaration_of (name, app) =
            match app with
            | J.Obj fields ->
                let count key =
                  List.length (List.filter (fun (k, _) -> k = key) fields)
                in
                if count "id" > 1 || count "category" > 1 then
                  Error "duplicate field"
                else
                  (match
                     ( J.get_string "id" app,
                       match J.get "category" app with
                       | None | Some J.Null -> Ok None
                       | Some (J.Str category) -> Ok (Some category)
                       | Some _ -> Error "invalid type: expected a string" )
                   with
                  | Some id, Ok category ->
                      Ok
                        { declaration_name = name;
                          declaration_connector_id = id;
                          declaration_category = cleaned_category category }
                  | _, (Error _ as e) -> e
                  | None, Ok _ -> Error "missing field `id`")
            | _ -> Error "invalid type: expected struct PluginAppConfig"
          in
          List.fold_left
            (fun acc app ->
              match (acc, declaration_of app) with
              | Ok declarations, Ok declaration ->
                  Ok (declarations @ [ declaration ])
              | (Error _ as e), _ -> e
              | Ok _, (Error _ as e) -> e)
            (Ok []) apps
      | [ (_, _) ] -> Error "invalid type: expected a map"
      | _ -> Error "duplicate field `apps`")
  | _ -> Error "invalid type: expected struct PluginAppFile"

let parse_plugin_app_config contents =
  match J.of_string contents with
  | Error _ as e -> e
  | Ok json -> parse_plugin_app_config_value json

(* snapshot.rs PluginConnectorSource / ConnectorSnapshot. *)
type plugin_connector_source = {
  source_plugin_id : string;
  source_plugin_display_name : string;
  source_connector_ids : string list;
}

let plugin_source_from_connector_ids plugin_id display_name connector_ids =
  let seen = Hashtbl.create 8 in
  let connector_ids =
    List.filter
      (fun id ->
        trim id <> ""
        &&
        if Hashtbl.mem seen id then false
        else (
          Hashtbl.replace seen id ();
          true))
      connector_ids
  in
  { source_plugin_id = plugin_id;
    source_plugin_display_name = display_name;
    source_connector_ids = connector_ids }

let plugin_source_new plugin_id display_name declarations =
  plugin_source_from_connector_ids plugin_id display_name
    (List.map (fun d -> d.declaration_connector_id) declarations)

type connector_snapshot = {
  snapshot_connector_ids : string list;
  snapshot_plugin_names : (string * string list) list;
  snapshot_disabled_ids : string list;
}

(* from_plugin_sources: disabled sources contribute only to
   the disabled set; canonical-disabled ids are skipped as
   contributors; first contribution order wins; plugin names
   sorted+deduped; disabled retains only unselected ids, then
   canonical-disabled are unioned back in. *)
let connector_snapshot_from_plugin_sources sources disabled_plugin_ids
    canonical_disabled =
  let connector_ids = ref [] in
  let seen = Hashtbl.create 8 in
  let names : (string, string list ref) Hashtbl.t = Hashtbl.create 8 in
  let disabled = ref [] in
  List.iter
    (fun source ->
      if List.mem source.source_plugin_id disabled_plugin_ids then
        disabled := source.source_connector_ids @ !disabled
      else
        List.iter
          (fun id ->
            if List.mem id canonical_disabled then ()
            else (
              if not (Hashtbl.mem seen id) then (
                Hashtbl.replace seen id ();
                connector_ids := id :: !connector_ids);
              let entry =
                match Hashtbl.find_opt names id with
                | Some entry -> entry
                | None ->
                    let entry = ref [] in
                    Hashtbl.replace names id entry;
                    entry
              in
              entry := source.source_plugin_display_name :: !entry))
          source.source_connector_ids)
    sources;
  let connector_ids = List.rev !connector_ids in
  let snapshot_plugin_names =
    List.map
      (fun id -> (id, dedup_sorted !(Hashtbl.find names id)))
      connector_ids
  in
  let disabled =
    List.filter (fun id -> not (Hashtbl.mem seen id)) !disabled
    @ canonical_disabled
  in
  { snapshot_connector_ids = connector_ids;
    snapshot_plugin_names;
    snapshot_disabled_ids = dedup_sorted disabled }

let snapshot_plugin_display_names snapshot id =
  Option.value (List.assoc_opt id snapshot.snapshot_plugin_names) ~default:[]

(* merge.rs plugin_connector_to_app_info shape, as consumed by
   filter.rs: blank app named by id, NOT accessible (merge can
   still upgrade it), install URL. *)
let plugin_connector_to_app_info connector_id =
  { (C.app_info_blank connector_id) with
    C.is_accessible = false;
    install_url =
      Some (C.connector_install_url connector_id connector_id) }

(* filter.rs filter_tool_suggest_discoverable_connectors: the
   directory future is only awaited when candidates remain
   after removing accessible ids; leftovers become plugin
   apps; final sort is name then id (not accessibility). *)
let filter_tool_suggest_discoverable_connectors ~directory
    accessible_connectors discoverable_ids =
  let discoverable_ids =
    List.fold_right
      (fun id acc -> if List.mem id acc then acc else id :: acc)
      discoverable_ids []
  in
  let remaining =
    List.filter
      (fun id ->
        not
          (List.exists
             (fun (app : C.app_info) -> app.is_accessible && app.id = id)
             accessible_connectors))
      discoverable_ids
  in
  if remaining = [] then []
  else
    let from_directory =
      List.filter
        (fun (app : C.app_info) -> List.mem app.id remaining)
        (directory ())
    in
    let leftover =
      List.filter
        (fun id ->
          not
            (List.exists (fun (app : C.app_info) -> app.id = id)
               from_directory))
        remaining
    in
    let connectors =
      from_directory @ List.map plugin_connector_to_app_info leftover
    in
    List.sort
      (fun (a : C.app_info) (b : C.app_info) ->
        match String.compare a.name b.name with
        | 0 -> String.compare a.id b.id
        | n -> n)
      connectors

(* directory_cache.rs: schema 1, cache/codex_app_directory,
   filename sha1 of the cache-key JSON. Parse failure or
   schema mismatch removes the file and reports Invalid;
   NotFound is Missing; other read errors are Invalid with a
   warning. Write is plain fs::write (not atomic), pretty
   JSON, all failures silent. *)
let connector_directory_disk_cache_schema_version = 1
let connector_directory_disk_cache_dir = "cache/codex_app_directory"

type directory_cache_context = {
  directory_codex_home : string;
  directory_cache_key_json : string;
}

let directory_cache_path context =
  join_path
    (join_path context.directory_codex_home
       connector_directory_disk_cache_dir)
    (sha1_hex context.directory_cache_key_json ^ ".json")

type directory_disk_load =
  | Directory_hit of C.app_info list
  | Directory_missing
  | Directory_invalid

let app_info_to_json (app : C.app_info) =
  let opt_str = Option.fold ~none:J.null ~some:J.str in
  let opt_map = function
    | None -> J.null
    | Some pairs -> J.obj (List.map (fun (k, v) -> (k, J.str v)) pairs)
  in
  J.obj
    [ ("id", J.str app.id);
      ("name", J.str app.name);
      ("description", opt_str app.description);
      ("logoUrl", opt_str app.logo_url);
      ("logoUrlDark", opt_str app.logo_url_dark);
      ("iconAssets", opt_map app.icon_assets);
      ("iconDarkAssets", opt_map app.icon_dark_assets);
      ("distributionChannel", opt_str app.distribution_channel);
      ("branding", Option.value app.branding ~default:J.null);
      ("appMetadata", Option.value app.app_metadata ~default:J.null);
      ("labels", opt_map app.labels);
      ("installUrl", opt_str app.install_url);
      ("isAccessible", J.bool app.is_accessible);
      ("isEnabled", J.bool app.is_enabled);
      ( "pluginDisplayNames",
        J.arr (List.map J.str app.plugin_display_names) ) ]

(* ConnectorDirectoryDiskCache serde shape: schema_version is
   a required u8, connectors a required AppInfo list, known
   fields may not repeat, unknown fields are ignored.  A
   schema-version mismatch is rejected here too; upstream
   reports both that and parse failure as Invalid and removes
   the file. *)
let directory_disk_cache_of_json json =
  match strict_fields json [ "schema_version"; "connectors" ] with
  | None -> None
  | Some _ -> (
      match
        ( u8_of_json (J.get "schema_version" json),
          J.get_list "connectors" json )
      with
      | Some schema_version, Some items
        when schema_version = connector_directory_disk_cache_schema_version ->
          let parsed = List.map C.app_info_of_json items in
          if List.for_all Option.is_some parsed then
            Some (List.filter_map Fun.id parsed)
          else None
      | _ -> None)

let load_cached_directory_connectors_from_disk context =
  let path = directory_cache_path context in
  let read =
    try
      let ic = open_in_bin path in
      let bytes = really_input_string ic (in_channel_length ic) in
      close_in ic;
      Ok bytes
    with Sys_error _ ->
      if Sys.file_exists path then Error `Invalid else Error `Missing
  in
  match read with
  | Error `Missing -> Directory_missing
  | Error `Invalid -> Directory_invalid
  | Ok bytes -> (
      match J.of_string bytes with
      | Error _ ->
          (try Sys.remove path with Sys_error _ -> ());
          Directory_invalid
      | Ok json -> (
          match directory_disk_cache_of_json json with
          | Some connectors -> Directory_hit connectors
          | None ->
              (try Sys.remove path with Sys_error _ -> ());
              Directory_invalid))
let write_cached_directory_connectors_to_disk context connectors =
  let path = directory_cache_path context in
  let parent =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path 0 i
    | None -> "."
  in
  let rec mkdir_all dir =
    if dir = "" || dir = "/" || Sys.file_exists dir then true
    else
      match String.rindex_opt dir '/' with
      | Some i when i > 0 ->
          mkdir_all (String.sub dir 0 i)
          &&
          (try
             Unix.mkdir dir 0o777;
             true
           with Unix.Unix_error (Unix.EEXIST, _, _) -> true
                | Unix.Unix_error _ -> false)
      | _ -> (
          try
            Unix.mkdir dir 0o777;
            true
          with Unix.Unix_error (Unix.EEXIST, _, _) -> true
               | Unix.Unix_error _ -> false)
  in
  if mkdir_all parent then
    let bytes =
      J.to_string_pretty
        (J.obj
           [ ( "schema_version",
               J.int connector_directory_disk_cache_schema_version );
             ("connectors", J.arr (List.map app_info_to_json connectors)) ])
    in
    try
      let oc = open_out_bin path in
      output_string oc bytes;
      close_out oc
    with Sys_error _ -> ()

(* metadata.rs label/slug/sanitize surface. *)
let connector_display_label (app : C.app_info) = app.name
let connector_mention_slug_from_name name = C.connector_name_slug name

let sanitize_name name =
  String.map
    (fun c -> if c = '-' then '_' else c)
    (C.connector_name_slug name)

(* ================================================================== *)
(* 4. App tool policy (app_tool_policy.rs)                             *)
(* ================================================================== *)

(* AppToolApproval serde snake_case, default Auto. *)
type app_tool_approval =
  | Approval_auto
  | Approval_prompt
  | Approval_writes
  | Approval_approve

let app_tool_approval_name = function
  | Approval_auto -> "auto"
  | Approval_prompt -> "prompt"
  | Approval_writes -> "writes"
  | Approval_approve -> "approve"

let app_tool_approval_of_name = function
  | "auto" -> Some Approval_auto
  | "prompt" -> Some Approval_prompt
  | "writes" -> Some Approval_writes
  | "approve" -> Some Approval_approve
  | _ -> None

(* restrict_to: Prompt dominates; Approve is identity; Auto
   and Writes are incomparable, their intersection is
   Prompt. *)
let app_tool_approval_restrict_to self requested =
  match (self, requested) with
  | Approval_prompt, _ | _, Approval_prompt -> Approval_prompt
  | Approval_approve, mode | mode, Approval_approve -> mode
  | Approval_auto, Approval_auto -> Approval_auto
  | Approval_writes, Approval_writes -> Approval_writes
  | Approval_auto, Approval_writes | Approval_writes, Approval_auto ->
      Approval_prompt

type approvals_reviewer = Reviewer_user | Reviewer_auto_review

(* Config shapes (codex-config types, provider-side view):
   AppsConfigToml { _default, apps }, AppConfig fields,
   per-tool and per-link tables. for_tool matches by name,
   then by title when a title is present. *)
type app_tool_config = {
  tool_enabled : bool option;
  tool_approval_mode : app_tool_approval option;
  tool_approvals_reviewer : approvals_reviewer option;
}

type app_link_config = {
  link_default_tools_approval_mode : app_tool_approval option;
  link_approvals_reviewer : approvals_reviewer option;
}

type app_config = {
  app_enabled : bool; (* serde default true *)
  app_destructive_enabled : bool option;
  app_open_world_enabled : bool option;
  app_default_tools_enabled : bool option;
  app_default_tools_approval_mode : app_tool_approval option;
  app_approvals_reviewer : approvals_reviewer option;
  app_tools : (string * app_tool_config) list option;
  app_links : (string * app_link_config) list option;
}

let app_config_default =
  { app_enabled = true;
    app_destructive_enabled = None;
    app_open_world_enabled = None;
    app_default_tools_enabled = None;
    app_default_tools_approval_mode = None;
    app_approvals_reviewer = None;
    app_tools = None;
    app_links = None }

type apps_default_config = {
  default_enabled : bool;
  default_destructive_enabled : bool;
  default_open_world_enabled : bool;
  default_tools_approval_mode : app_tool_approval option;
  default_approvals_reviewer : approvals_reviewer option;
}

type apps_config = {
  apps_default : apps_default_config option;
  apps : (string * app_config) list;
}

(* Requirements apps: per-app enabled + per-tool approval. *)
type apps_requirements = {
  requirements_apps :
    (string * (bool option * (string * app_tool_approval option) list)) list;
}

type app_tool_policy = { policy_enabled : bool; policy_approval : app_tool_approval }

let app_tool_policy_default =
  { policy_enabled = true; policy_approval = Approval_auto }

type app_tool_policy_input = {
  input_connector_id : string option;
  input_link_id : string option;
  input_tool_name : string;
  input_tool_title : string option;
  input_destructive_hint : bool option;
  input_open_world_hint : bool option;
}

let tools_for_tool tools name title =
  match List.assoc_opt name tools with
  | Some _ as found -> found
  | None -> Option.bind title (fun title -> List.assoc_opt title tools)

let app_is_enabled apps_config connector_id =
  let default_enabled =
    match apps_config.apps_default with
    | Some defaults -> defaults.default_enabled
    | None -> true
  in
  match
    Option.bind connector_id (fun id -> List.assoc_opt id apps_config.apps)
  with
  | Some app -> app.app_enabled
  | None -> default_enabled

let managed_app_tool_approval requirements connector_id tool_name =
  match (requirements, connector_id) with
  | Some requirements, Some connector_id -> (
      match List.assoc_opt connector_id requirements.requirements_apps with
      | Some (_, tools) -> (
          match List.assoc_opt tool_name tools with
          | Some approval -> approval
          | None -> None)
      | None -> None)
  | _ -> None

(* app_tool_policy_from_apps_config: approval precedence
   managed > tool > link default > app default > global
   default (only with a connector id) > Auto. Enablement:
   app disabled wins; then tool enabled; then app
   default_tools_enabled; then destructive/open-world gates
   with hints defaulting true. *)
let app_tool_policy_from_apps_config apps_config input managed_approval =
  match apps_config with
  | None ->
      { policy_enabled = true;
        policy_approval =
          Option.value managed_approval ~default:Approval_auto }
  | Some apps_config ->
      let app =
        Option.bind input.input_connector_id (fun id ->
            List.assoc_opt id apps_config.apps)
      in
      let tool_config =
        Option.bind app (fun app ->
            Option.bind app.app_tools (fun tools ->
                tools_for_tool tools input.input_tool_name
                  input.input_tool_title))
      in
      let approval =
        let or_else a f = match a with Some _ -> a | None -> f () in
        or_else managed_approval (fun () ->
            Option.bind tool_config (fun tool -> tool.tool_approval_mode))
        |> fun a -> or_else a (fun () ->
            Option.bind input.input_link_id (fun link_id ->
                Option.bind app (fun app ->
                    Option.bind app.app_links (fun links ->
                        Option.bind (List.assoc_opt link_id links)
                          (fun link ->
                            link.link_default_tools_approval_mode)))))
        |> fun a -> or_else a (fun () ->
            Option.bind app (fun app ->
                app.app_default_tools_approval_mode))
        |> fun a -> or_else a (fun () ->
            match (input.input_connector_id, apps_config.apps_default) with
            | Some _, Some defaults -> defaults.default_tools_approval_mode
            | _ -> None)
        |> Option.value ~default:Approval_auto
      in
      if not (app_is_enabled apps_config input.input_connector_id) then
        { policy_enabled = false; policy_approval = approval }
      else
        match Option.bind tool_config (fun tool -> tool.tool_enabled) with
        | Some enabled -> { policy_enabled = enabled; policy_approval = approval }
        | None -> (
            match
              Option.bind app (fun app -> app.app_default_tools_enabled)
            with
            | Some enabled ->
                { policy_enabled = enabled; policy_approval = approval }
            | None ->
                let defaults = apps_config.apps_default in
                let destructive_enabled =
                  match
                    Option.bind app (fun app -> app.app_destructive_enabled)
                  with
                  | Some value -> value
                  | None -> (
                      match defaults with
                      | Some defaults -> defaults.default_destructive_enabled
                      | None -> true)
                in
                let open_world_enabled =
                  match
                    Option.bind app (fun app -> app.app_open_world_enabled)
                  with
                  | Some value -> value
                  | None -> (
                      match defaults with
                      | Some defaults -> defaults.default_open_world_enabled
                      | None -> true)
                in
                let destructive_hint =
                  Option.value input.input_destructive_hint ~default:true
                in
                let open_world_hint =
                  Option.value input.input_open_world_hint ~default:true
                in
                { policy_enabled =
                    (destructive_enabled || not destructive_hint)
                    && (open_world_enabled || not open_world_hint);
                  policy_approval = approval })

(* apply_requirements_apps_constraints: requirement
   enabled=false forces the app entry disabled, creating it
   with defaults when absent. *)
let apply_requirements_apps_constraints apps_config requirements =
  match requirements with
  | None -> apps_config
  | Some requirements ->
      List.fold_left
        (fun config (app_id, (enabled, _tools)) ->
          if enabled = Some false then
            let app =
              Option.value (List.assoc_opt app_id config.apps)
                ~default:app_config_default
            in
            { config with
              apps =
                (app_id, { app with app_enabled = false })
                :: List.remove_assoc app_id config.apps }
          else config)
        apps_config requirements.requirements_apps

(* effective_apps_config: None only when there was no config
   and constraints added neither default nor apps. *)
let effective_apps_config apps_config requirements =
  let had = Option.is_some apps_config in
  let config =
    apply_requirements_apps_constraints
      (Option.value apps_config
         ~default:{ apps_default = None; apps = [] })
      requirements
  in
  if had || config.apps_default <> None || config.apps <> [] then Some config
  else None

type app_tool_policy_evaluator = {
  evaluator_apps_config : apps_config option;
  evaluator_requirements : apps_requirements option;
}

let evaluator_from_parts apps_config requirements =
  { evaluator_apps_config = effective_apps_config apps_config requirements;
    evaluator_requirements = requirements }

let evaluator_policy evaluator input =
  let managed =
    managed_app_tool_approval evaluator.evaluator_requirements
      input.input_connector_id input.input_tool_name
  in
  app_tool_policy_from_apps_config evaluator.evaluator_apps_config input
    managed

(* configured_reviewer precedence: tool > link > app > default. *)
let evaluator_configured_reviewer evaluator connector_id link_id tool =
  match evaluator.evaluator_apps_config with
  | None -> None
  | Some apps ->
      let app =
        Option.bind connector_id (fun id -> List.assoc_opt id apps.apps)
      in
      let from_tool =
        Option.bind tool (fun (name, title) ->
            Option.bind app (fun app ->
                Option.bind app.app_tools (fun tools ->
                    Option.bind (tools_for_tool tools name title)
                      (fun tool -> tool.tool_approvals_reviewer))))
      in
      let from_link =
        Option.bind link_id (fun link_id ->
            Option.bind app (fun app ->
                Option.bind app.app_links (fun links ->
                    Option.bind (List.assoc_opt link_id links) (fun link ->
                        link.link_approvals_reviewer))))
      in
      let from_app =
        Option.bind app (fun app -> app.app_approvals_reviewer)
      in
      let from_default =
        Option.bind apps.apps_default (fun defaults ->
            defaults.default_approvals_reviewer)
      in
      let or_else a b = match a with Some _ -> a | None -> b in
      or_else (or_else (or_else from_tool from_link) from_app) from_default

let evaluator_app_enabled evaluator connector_id =
  match evaluator.evaluator_apps_config with
  | Some config -> app_is_enabled config (Some connector_id)
  | None -> true

(* apply_app_enabled_state: unconfigured apps keep source
   state unless a _default exists. *)
let evaluator_apply_app_enabled_state evaluator apps =
  match evaluator.evaluator_apps_config with
  | None -> apps
  | Some config ->
      List.map
        (fun (app : C.app_info) ->
          if
            config.apps_default <> None
            || List.mem_assoc app.id config.apps
          then { app with C.is_enabled = evaluator_app_enabled evaluator app.id }
          else app)
        apps

(* connector_supports_encrypted_arguments: the upstream
   registry is empty at 52baeae, so this is always false;
   the plugin-enabled/allows checks are kept in shape. *)
let encrypted_arguments_connectors : (string * string) list = []

let connector_supports_encrypted_arguments ~plugins connector_id =
  List.exists
    (fun (id, plugin) ->
      Some id = connector_id
      && (match List.assoc_opt plugin plugins with
          | Some (enabled, allows) -> enabled = Some true && allows
          | None -> false))
    encrypted_arguments_connectors

(* apps_config_overlays ordering over a decoded effective
   config view: enabled+allowed plugins sorted by name,
   applied in reverse (earlier names win under merge),
   plugin _default removed, empty overlays skipped, top-level
   apps last. Input rows: (name, enabled, allows, has_apps,
   apps_nonempty_after_default_removal). *)
let apps_config_overlay_prefixes plugins has_top_level_apps =
  let eligible =
    List.filter
      (fun (_name, enabled, allows, has_apps, nonempty) ->
        Option.value enabled ~default:true && allows && has_apps && nonempty)
      plugins
  in
  let sorted =
    List.sort (fun (a, _, _, _, _) (b, _, _, _, _) -> String.compare a b)
      eligible
  in
  List.map
    (fun (name, _, _, _, _) -> "plugins." ^ name ^ ".apps")
    (List.rev sorted)
  @ if has_top_level_apps then [ "apps" ] else []

(* apps_config_origins_from_layer_stack: later overlays win;
   plugin prefixes never contribute _default fields. *)
let apps_config_origins overlay_prefixes source_origins =
  List.fold_left
    (fun origins prefix ->
      let prefix = prefix ^ "." in
      List.fold_left
        (fun origins (path, origin) ->
          if starts_with path prefix then
            let field =
              String.sub path (String.length prefix)
                (String.length path - String.length prefix)
            in
            if prefix = "apps." || not (starts_with field "_default.") then
              ("apps." ^ field, origin) :: List.remove_assoc ("apps." ^ field) origins
            else origins
          else origins)
        origins source_origins)
    [] overlay_prefixes

(* _default.enabled=false inheritance: plugin-only apps with
   no explicit enabled inherit false; top-level apps do not. *)
(* Rows carry whether [enabled] was explicit in the merged
   table: upstream entry().or_insert(false) never overrides
   an explicit plugin enabled=true. *)
let inherit_default_disabled ~top_level_ids ~default_enabled apps =
  List.map
    (fun (id, explicit_enabled, app) ->
      if
        default_enabled = Some false
        && (not (List.mem id top_level_ids))
        && not explicit_enabled
      then (id, { app with app_enabled = false })
      else (id, app))
    apps

(* remove_tool_preapprovals when app_tool_preapproval_disabled:
   Approve normalizes to Some Auto (never cleared, so it no
   longer inherits) in the _default, per-app default, per-tool
   and per-link modes; Auto/Prompt/Writes/absent stand. *)
let remove_tool_preapprovals apps_config =
  let normalize = function
    | Some Approval_approve -> Some Approval_auto
    | other -> other
  in
  { apps_default =
      Option.map
        (fun defaults ->
          { defaults with
            default_tools_approval_mode =
              normalize defaults.default_tools_approval_mode })
        apps_config.apps_default;
    apps =
      List.map
        (fun (id, app) ->
          ( id,
            { app with
              app_default_tools_approval_mode =
                normalize app.app_default_tools_approval_mode;
              app_tools =
                Option.map
                  (List.map (fun (name, tool) ->
                       ( name,
                         { tool with
                           tool_approval_mode =
                             normalize tool.tool_approval_mode } )))
                  app.app_tools;
              app_links =
                Option.map
                  (List.map (fun (name, link) ->
                       ( name,
                         { link with
                           link_default_tools_approval_mode =
                             normalize
                               link.link_default_tools_approval_mode } )))
                  app.app_links } ))
        apps_config.apps }

(* ================================================================== *)
(* 5. Runtime projection (runtime_projection.rs)                       *)
(* ================================================================== *)

type connector_runtime_tool = {
  rt_connector_id : string option;
  rt_connector_name : string option;
  rt_tool_name : string;
  rt_tool_title : string option;
  rt_destructive_hint : bool option;
  rt_open_world_hint : bool option;
  rt_synthetic : bool;
  rt_model_visible : bool;
}

type installed_connector_runtime = {
  installed_id : string;
  installed_runtime_name : string option;
  installed_enabled : bool;
  installed_callable : bool;
}

(* installed_connector_runtime: synthetic and blank-id tools
   skipped; first non-blank runtime name wins; callable is
   any model-visible policy-allowed tool; rows BTreeMap
   (id-sorted); enabled from app policy. *)
let installed_connector_runtime evaluator tools =
  let table : (string, string option ref * bool ref) Hashtbl.t =
    Hashtbl.create 8
  in
  List.iter
    (fun tool ->
      if tool.rt_synthetic then ()
      else
        match Option.map trim tool.rt_connector_id with
        | None | Some "" -> ()
        | Some connector_id ->
            let runtime_name =
              Option.bind tool.rt_connector_name (fun name ->
                  let name = trim name in
                  if name = "" then None else Some name)
            in
            let name_ref, callable_ref =
              match Hashtbl.find_opt table connector_id with
              | Some entry -> entry
              | None ->
                  let entry = (ref None, ref false) in
                  Hashtbl.replace table connector_id entry;
                  entry
            in
            if !name_ref = None then name_ref := runtime_name;
            let policy =
              evaluator_policy evaluator
                { input_connector_id = Some connector_id;
                  input_link_id = None;
                  input_tool_name = tool.rt_tool_name;
                  input_tool_title = tool.rt_tool_title;
                  input_destructive_hint = tool.rt_destructive_hint;
                  input_open_world_hint = tool.rt_open_world_hint }
            in
            callable_ref :=
              !callable_ref || (tool.rt_model_visible && policy.policy_enabled))
    tools;
  Hashtbl.fold (fun id _ acc -> id :: acc) table []
  |> List.sort String.compare
  |> List.map (fun id ->
         let name_ref, callable_ref = Hashtbl.find table id in
         { installed_id = id;
           installed_runtime_name = !name_ref;
           installed_enabled = evaluator_app_enabled evaluator id;
           installed_callable = !callable_ref })

(* connector_tool_is_synthetic: meta.synthetic_link == true. *)
let connector_tool_is_synthetic meta =
  match meta with
  | Some json -> J.get_bool "synthetic_link" json = Some true
  | None -> false
