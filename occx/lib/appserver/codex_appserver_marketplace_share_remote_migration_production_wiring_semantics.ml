(* Completeness deepening round 79 (appserver line, dispatch
   round 78): blocked-arm re-audit plus marketplace / plugin
   share / app-read / remote-control / external-agent-migration
   / sample-cancel production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows, junction test repeats cfg(windows)), process-exec
   console exit (1, cfg(windows) on the test), managed
   preferences (1, cfg(target_os = "macos") on test and
   loader), feedback sandbox log (1, cfg(target_os =
   "windows") on test and helper), permission validation
   before provisioning (5, cfg(target_os = "windows") on the
   fn).  All fourteen stay Blocked (13 windows / 1 macOS);
   none is fake-converted and the rescan criteria in the
   verdict registry are unchanged.

   Wiring layer: these production arms were fail-open at
   decode (serde derive in app-server-protocol
   v2/{plugin,apps,remote_control,config,thread_sample}.rs
   runs before any processor body upstream):
   - marketplace/add dropped wrong-typed refName/sparsePaths
     entries; marketplace/remove never validated the name
     (validate_plugin_segment) and answered success without
     removing the installed root, and reported unknown names
     with non-upstream wording; marketplace/upgrade read a
     wrong-typed marketplaceName as "all" and answered an
     empty success for a named marketplace that is not a
     configured Git marketplace (upstream rejects).
   - plugin/reconcile ignored a wrong-typed reason;
     plugin/share/save never required pluginPath (an
     AbsolutePathBuf) and read unknown discoverability
     variants and malformed shareTargets as absent, so a
     LISTED/workspace gate could be bypassed by mistyping;
     share/updateTargets never required discoverability or
     shareTargets; share/checkout|delete conflated a missing
     remotePluginId with an invalid one.
   - app/read filter_map-dropped non-string appIds (so the
     100-id cap counted only survivors), defaulted a missing
     appIds to [], ignored wrong-typed threadId/includeTools
     and never loaded a named thread (upstream: cap, dedupe,
     then load_thread before the apps gate).
   - remoteControl enable/disable/pairing/start read a
     wrong-typed ephemeral/manualCode as false;
     client/list and client/revoke ignored their params
     entirely (required environmentId, clientId, u32 limit,
     asc|desc order); pairing/status read wrong-typed codes
     as absent.
   - externalAgentConfig/detect dropped wrong-typed
     includeHome/cwds entries and u32 caps; import defaulted
     a missing/wrong-typed migrationItems to [] and still
     wrote a history record and completion notification,
     accepting unknown itemType variants and malformed
     details; recordHistory likewise flattened wrong-typed
     itemTypeResults into an empty record instead of
     rejecting and writing nothing.
   - thread/sample/cancel answered empty success for a
     missing/wrong-typed requestId (required RequestId,
     deny_unknown_fields upstream).
   Decisions transcribed here, wired fail-closed in
   codex_appserver_account_marketplace_processors.ml,
   negative probes resident in codex_selftest.ml.  Live git
   marketplace upgrade, remote share service, connector
   metadata, remote-control transport and migration
   execution stay behind these decisions (registered, not
   fake-wired).  ococ overlap: none beyond generic JSON
   shapes; registered, no code copied. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/plugin.rs", 0);
    ("app-server-protocol/src/protocol/v2/apps.rs", 0);
    ("app-server-protocol/src/protocol/v2/remote_control.rs", 0);
    ("app-server-protocol/src/protocol/v2/config.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread_sample.rs", 0);
    ("app-server/src/request_processors/marketplace_processor.rs", 0);
    ("app-server/src/request_processors/plugins.rs", 0);
    ("app-server/src/request_processors/apps_processor/read.rs", 0);
    ("app-server/src/request_processors/remote_control_processor.rs", 0);
    ("app-server/src/external_agent_migration/processor.rs", 0);
    ("core-plugins/src/marketplace_remove.rs", 0);
    ("core-plugin-common/src/plugin_id.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let ( let* ) = Result.bind

(* ---- shared strict decode primitives ---- *)

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

(* #[serde(default)] bool: absent is false, null/wrong type
   rejects instead of reading as false. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let is_u32_text text =
  text <> ""
  && String.for_all (fun c -> c >= '0' && c <= '9') text
  &&
  match Int64.of_string_opt text with
  | Some value -> value <= 4294967295L
  | None -> false

let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number text) when is_u32_text text ->
      Ok (Some (Int64.of_string text))
  | Some _ -> Error (type_error name "an unsigned 32-bit integer")

let string_array name = function
  | J.Array items ->
      if List.for_all (function J.String _ -> true | _ -> false) items
      then Ok (List.filter_map J.as_string items)
      else Error (type_error name "an array of strings")
  | _ -> Error (type_error name "an array of strings")

let required_string_array params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some value -> string_array name value

let optional_string_array params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some value ->
      let* items = string_array name value in
      Ok (Some items)

let required_array params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.Array items) -> Ok items
  | Some _ -> Error (type_error name "an array")

let enum_string params name variants =
  let* value = required_string params name in
  if List.mem value variants then Ok value
  else
    Error
      (Printf.sprintf "unknown variant `%s` for `%s`" value name)

let optional_enum_string params name variants =
  let* value = optional_string params name in
  match value with
  | None -> Ok None
  | Some value ->
      if List.mem value variants then Ok (Some value)
      else
        Error
          (Printf.sprintf "unknown variant `%s` for `%s`" value name)

(* ---- marketplace ---- *)

(* core-plugin-common validate_plugin_segment for a marketplace
   name: non-empty, ASCII letters/digits/`_`/`-` only (dots are
   plugin-name only), so `..` and separators never reach the
   install-root join. *)
let validate_marketplace_name name =
  if name = "" then
    Error "invalid marketplace name: must not be empty"
  else if
    not
      (String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '-' || c = '_')
         name)
  then
    Error
      "invalid marketplace name: only ASCII letters, digits, `_`, \
       and `-` are allowed"
  else Ok name

let marketplace_add_of_params params =
  let* source = required_string params "source" in
  let* ref_name = optional_string params "refName" in
  let* sparse_paths = optional_string_array params "sparsePaths" in
  Ok (source, ref_name, sparse_paths)

let marketplace_remove_of_params params =
  let* name = required_string params "marketplaceName" in
  validate_marketplace_name name

let marketplace_upgrade_of_params params =
  optional_string params "marketplaceName"

let marketplace_not_git_error name =
  Printf.sprintf
    "marketplace `%s` is not configured as a Git marketplace" name

let marketplace_not_configured_error name =
  Printf.sprintf
    "marketplace `%s` is not configured or installed" name

let plugin_reconcile_of_params params =
  optional_string params "reason"

(* ---- plugin share ---- *)

type share_target = {
  principal_type : string;
  principal_id : string;
  role : string;
}

let share_target_of_json target =
  match target with
  | J.Object _ ->
      let* principal_type =
        enum_string target "principalType"
          [ "user"; "group"; "workspace" ]
      in
      let* principal_id = required_string target "principalId" in
      let* role = enum_string target "role" [ "reader"; "editor" ] in
      Ok { principal_type; principal_id; role }
  | _ -> Error (type_error "shareTargets" "an array of objects")

let share_targets_of_json name value =
  match value with
  | J.Array items ->
      List.fold_left
        (fun acc item ->
          let* targets = acc in
          let* target = share_target_of_json item in
          Ok (targets @ [ target ]))
        (Ok []) items
  | _ -> Error (type_error name "an array")

let optional_share_targets params =
  match J.find "shareTargets" params with
  | None | Some J.Null -> Ok None
  | Some value ->
      let* targets = share_targets_of_json "shareTargets" value in
      Ok (Some targets)

let has_workspace_principal targets =
  List.exists (fun t -> t.principal_type = "workspace") targets

type share_save = {
  plugin_path : string;
  remote_plugin_id : string option;
  discoverability : string option;
  share_targets : share_target list option;
}

(* pluginPath is an AbsolutePathBuf: required, and a relative
   path rejects at decode before any share gate. *)
let share_save_of_params params =
  let* plugin_path = required_string params "pluginPath" in
  if plugin_path = "" || plugin_path.[0] <> '/' then
    Error
      "Invalid request: AbsolutePathBuf deserialized without a \
       base path"
  else
    let* remote_plugin_id = optional_string params "remotePluginId" in
    let* discoverability =
      optional_enum_string params "discoverability"
        [ "LISTED"; "UNLISTED"; "PRIVATE" ]
    in
    let* share_targets = optional_share_targets params in
    Ok { plugin_path; remote_plugin_id; discoverability; share_targets }

let share_update_targets_of_params params =
  let* remote_plugin_id = required_string params "remotePluginId" in
  let* discoverability =
    enum_string params "discoverability"
      [ "UNLISTED"; "PRIVATE"; "LISTED" ]
  in
  let* raw_targets = required_array params "shareTargets" in
  let* share_targets =
    share_targets_of_json "shareTargets" (J.Array raw_targets)
  in
  Ok (remote_plugin_id, discoverability, share_targets)

let share_remote_id_of_params params =
  required_string params "remotePluginId"

(* ---- app/read ---- *)

let app_read_max_ids = 100

let app_read_cap_error =
  Printf.sprintf "app/read accepts at most %d appIds" app_read_max_ids

let app_read_of_params params =
  let* app_ids = required_string_array params "appIds" in
  let* thread_id = optional_string params "threadId" in
  let* include_tools = defaulted_bool params "includeTools" in
  Ok (app_ids, thread_id, include_tools)

let dedupe_preserving_order ids =
  let seen = Hashtbl.create 16 in
  List.filter
    (fun id ->
      if Hashtbl.mem seen id then false
      else begin
        Hashtbl.add seen id ();
        true
      end)
    ids

(* ---- remote control ---- *)

let remote_ephemeral_of_params params =
  defaulted_bool params "ephemeral"

let remote_pairing_start_of_params params =
  defaulted_bool params "manualCode"

let remote_pairing_status_of_params params =
  let* pairing_code = optional_string params "pairingCode" in
  let* manual_code = optional_string params "manualPairingCode" in
  Ok (pairing_code, manual_code)

let remote_client_list_of_params params =
  let* environment_id = required_string params "environmentId" in
  let* cursor = optional_string params "cursor" in
  let* limit = optional_u32 params "limit" in
  let* order =
    optional_enum_string params "order" [ "asc"; "desc" ]
  in
  Ok (environment_id, cursor, limit, order)

let remote_client_revoke_of_params params =
  let* environment_id = required_string params "environmentId" in
  let* client_id = required_string params "clientId" in
  Ok (environment_id, client_id)

(* ---- external agent migration ---- *)

let migration_item_types =
  [
    "AGENTS_MD"; "CONFIG"; "SKILLS"; "PLUGINS"; "MCP_SERVER_CONFIG";
    "SUBAGENTS"; "HOOKS"; "COMMANDS"; "MEMORY"; "SESSIONS";
  ]

let external_detect_of_params params =
  let* include_home = defaulted_bool params "includeHome" in
  let* cwds = optional_string_array params "cwds" in
  let* _max_age = optional_u32 params "maxSessionAgeDays" in
  let* _max_sessions = optional_u32 params "maxSessions" in
  let* _source = optional_string params "source" in
  let* _migration_source = optional_string params "migrationSource" in
  Ok (include_home, Option.value cwds ~default:[])

(* MigrationDetails: every list defaults to [], but a present
   list rejects on malformed entries instead of dropping them;
   named migrations require `name`, sessions require path+cwd. *)
let migration_details_of_json details =
  match details with
  | J.Object _ ->
      let named field =
        match J.find field details with
        | None -> Ok ()
        | Some (J.Array items) ->
            if
              List.for_all
                (fun item ->
                  match required_string item "name" with
                  | Ok _ -> true
                  | Error _ -> false)
                items
            then Ok ()
            else
              Error
                (type_error field "an array of objects with a name")
        | Some _ -> Error (type_error field "an array")
      in
      let* () = named "skills" in
      let* () = named "mcpServers" in
      let* () = named "hooks" in
      let* () = named "subagents" in
      let* () = named "commands" in
      let* () =
        match J.find "plugins" details with
        | None -> Ok ()
        | Some (J.Array items) ->
            if
              List.for_all
                (fun item ->
                  match
                    ( required_string item "marketplaceName",
                      required_string_array item "pluginNames" )
                  with
                  | Ok _, Ok _ -> true
                  | _ -> false)
                items
            then Ok ()
            else
              Error
                (type_error "plugins"
                   "an array of marketplaceName/pluginNames objects")
        | Some _ -> Error (type_error "plugins" "an array")
      in
      let* () =
        match J.find "sessions" details with
        | None -> Ok ()
        | Some (J.Array items) ->
            if
              List.for_all
                (fun item ->
                  match
                    ( required_string item "path",
                      required_string item "cwd",
                      optional_string item "title" )
                  with
                  | Ok _, Ok _, Ok _ -> true
                  | _ -> false)
                items
            then Ok ()
            else
              Error
                (type_error "sessions"
                   "an array of path/cwd objects")
        | Some _ -> Error (type_error "sessions" "an array")
      in
      let* _memory =
        match J.find "memory" details with
        | None -> Ok []
        | Some value -> string_array "memory" value
      in
      Ok ()
  | _ -> Error (type_error "details" "an object")

let migration_item_of_json item =
  match item with
  | J.Object _ ->
      let* _item_type =
        enum_string item "itemType" migration_item_types
      in
      let* _description = required_string item "description" in
      let* _cwd = optional_string item "cwd" in
      let* () =
        match J.find "details" item with
        | None | Some J.Null -> Ok ()
        | Some details -> migration_details_of_json details
      in
      Ok item
  | _ -> Error (type_error "migrationItems" "an array of objects")

let external_import_of_params params =
  let* raw_items = required_array params "migrationItems" in
  let* items =
    List.fold_left
      (fun acc item ->
        let* items = acc in
        let* item = migration_item_of_json item in
        Ok (items @ [ item ]))
      (Ok []) raw_items
  in
  let* _source = optional_string params "source" in
  let* provider_id = optional_string params "providerId" in
  let* _migration_source = optional_string params "migrationSource" in
  Ok (items, provider_id)

(* A MEMORY item with no selected memory rejects verbatim
   (external_agent_migration processor import gate). *)
let memory_without_selection items =
  List.exists
    (fun item ->
      J.string_field "itemType" item = Some "MEMORY"
      &&
      match J.find "details" item with
      | Some details -> (
          match J.find "memory" details with
          | Some (J.Array (_ :: _)) -> false
          | _ -> true)
      | None -> true)
    items

let history_success_of_json entry =
  match entry with
  | J.Object _ ->
      let* _item_type =
        enum_string entry "itemType" migration_item_types
      in
      let* _cwd = optional_string entry "cwd" in
      let* _source = optional_string entry "source" in
      let* _target = optional_string entry "target" in
      let* _title = optional_string entry "title" in
      Ok entry
  | _ -> Error (type_error "successes" "an array of objects")

let history_failure_of_json entry =
  match entry with
  | J.Object _ ->
      let* _item_type =
        enum_string entry "itemType" migration_item_types
      in
      let* _error_type = optional_string entry "errorType" in
      let* _sub_error_type = optional_string entry "subErrorType" in
      let* _stage = required_string entry "failureStage" in
      let* _message = required_string entry "message" in
      let* _cwd = optional_string entry "cwd" in
      let* _source = optional_string entry "source" in
      Ok entry
  | _ -> Error (type_error "failures" "an array of objects")

let history_entries name decode entries =
  List.fold_left
    (fun acc entry ->
      let* entries = acc in
      let* entry = decode entry in
      Ok (entries @ [ entry ]))
    (Ok []) entries
  |> Result.map_error (fun message ->
         if message = "" then type_error name "an array" else message)

let record_history_of_params params =
  let* provider_id = required_string params "providerId" in
  let* raw_results = required_array params "itemTypeResults" in
  let* results =
    List.fold_left
      (fun acc result ->
        let* results = acc in
        let* result =
          match result with
          | J.Object _ ->
              let* _item_type =
                enum_string result "itemType" migration_item_types
              in
              let* successes = required_array result "successes" in
              let* _successes =
                history_entries "successes" history_success_of_json
                  successes
              in
              let* failures = required_array result "failures" in
              let* _failures =
                history_entries "failures" history_failure_of_json
                  failures
              in
              Ok result
          | _ ->
              Error
                (type_error "itemTypeResults" "an array of objects")
        in
        Ok (results @ [ result ]))
      (Ok []) raw_results
  in
  Ok (provider_id, results)

(* ---- thread/sample/cancel ---- *)

(* ThreadSampleCancelParams { requestId } with
   deny_unknown_fields; RequestId is a string or an i64. *)
let sample_cancel_of_params params =
  match params with
  | J.Object fields ->
      let unknown =
        List.find_opt (fun (key, _) -> key <> "requestId") fields
      in
      (match unknown with
       | Some (key, _) ->
           Error (Printf.sprintf "unknown field `%s`" key)
       | None -> (
           match J.find "requestId" params with
           | None -> Error "missing field `requestId`"
           | Some (J.String request_id) -> Ok request_id
           | Some (J.Number text) ->
               let digits =
                 if
                   String.length text > 0 && text.[0] = '-'
                 then String.sub text 1 (String.length text - 1)
                 else text
               in
               if
                 digits <> ""
                 && String.for_all
                      (fun c -> c >= '0' && c <= '9')
                      digits
                 && Option.is_some (Int64.of_string_opt text)
               then Ok text
               else
                 Error
                   (type_error "requestId" "a string or an integer")
           | Some _ ->
               Error (type_error "requestId" "a string or an integer")))
  | _ -> Error (type_error "params" "an object")
