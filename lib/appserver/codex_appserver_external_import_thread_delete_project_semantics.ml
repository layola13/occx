(* External-agent import/sync + thread/delete + projects decision
   core (completeness deepening round 38; appserver round37
   dispatch).

   Semantic 1:1 transcription of the decision core behind blocked
   census entries in app-server/tests/suite/v2/
   external_agent_config.rs, external_agent_import_sync.rs,
   thread_delete.rs and projects.rs.  Upstream sources:
   app-server/src/external_agent_migration/{processor,mod}.rs,
   request_processors/{thread_delete,projects}.rs,
   app-server-protocol v2/{config,project}.rs.  Live filesystem
   migration, model turns, sqlite stores, backend receipts and
   message boards stay behind these decisions (host effects are
   injected as inputs); nothing here claims a live import, delete
   or store ran.  The three entries whose core assertion is live
   concurrency stay blocked: detect not blocking config reads,
   import returning before the background session import finishes,
   and concurrent changed sessions checkpointing without a lost
   update.  ococ overlap (JSON framing) registered only. *)

let transcribed_modules =
  [
    "app-server/tests/suite/v2/external_agent_config.rs";
    "app-server/tests/suite/v2/external_agent_import_sync.rs";
    "app-server/tests/suite/v2/thread_delete.rs";
    "app-server/tests/suite/v2/projects.rs";
    "app-server/src/external_agent_migration/processor.rs";
    "app-server/src/request_processors/projects.rs";
    "app-server-protocol/src/protocol/v2/config.rs";
    "app-server-protocol/src/protocol/v2/project.rs";
  ]

(* ---- constants (upstream verbatim) ---- *)

let invalid_request_code = -32600
let invalid_params_code = -32602
let internal_error_code = -32603
let method_not_found_code = -32601

let memory_import_disabled_message =
  "external agent memory import is disabled"

let memory_selection_required_message =
  "memory import requires at least one selected memory"

let import_marker = "<EXTERNAL SESSION IMPORTED>"

let receipt_error_message =
  "Could not record the deletion with ChatGPT. Reconnect and try \
   deleting again."

let completed_notification = "externalAgentConfig/import/completed"
let project_changed_notification = "project/changed"
let thread_project_updated_notification = "thread/project/updated"
let thread_deleted_notification = "thread/deleted"

(* ExternalAgentConfigMigrationItemType serde renames (v2/config.rs):
   the wire is SCREAMING_SNAKE, never the variant name. *)
let item_type_wire = function
  | `Agents_md -> "AGENTS_MD"
  | `Config -> "CONFIG"
  | `Skills -> "SKILLS"
  | `Plugins -> "PLUGINS"
  | `Mcp_server_config -> "MCP_SERVER_CONFIG"
  | `Subagents -> "SUBAGENTS"
  | `Hooks -> "HOOKS"
  | `Commands -> "COMMANDS"
  | `Memory -> "MEMORY"
  | `Sessions -> "SESSIONS"

(* ---- external-agent detect / import ---- *)

(* [migrationSource] drives detect and import routing; the plain
   [source] field is attribution only (analytics/history) and never
   reroutes an import to another source home. *)
let effective_migration_source ~migration_source ~source:_ =
  migration_source

let analytics_source ~source = Option.value source ~default:""

(* A repository config directory replaced by a symlink into the
   codex home after detection is a redirect: the item is skipped
   silently (empty successes and failures for its type) and the
   global config is left byte-identical. *)
type import_item_outcome =
  | Imported
  | Skipped_redirect
  | Failed of string (* failure_stage *)

let repository_import_outcome ~redirected_after_detection =
  if redirected_after_detection then Skipped_redirect else Imported

let type_result_counts = function
  | Imported -> (1, 0)
  | Skipped_redirect -> (0, 0)
  | Failed _ -> (0, 1)

(* Config reload failure during detect suppresses only the
   memory item (its settings come from the reloaded config);
   non-memory items are still detected. *)
let detect_item_types ~config_reload_ok detected =
  if config_reload_ok then detected
  else List.filter (fun t -> t <> `Memory) detected

(* Memory import gates, in upstream order: the disabled gate
   (memory settings off) wins over the empty-selection gate. *)
let memory_import_gate ~include_memory ~selected =
  if not include_memory then Error memory_import_disabled_message
  else if selected = [] then Error memory_selection_required_message
  else Ok ()

type memory_version = V1 | V2

(* expect_legacy in the suite: a pre-existing legacy memories
   workspace, or any configured version other than v2 (including
   the default profile), dual-writes into the legacy tree. *)
let memory_expect_legacy ~legacy_workspace ~configured_version =
  legacy_workspace || configured_version <> Some V2

let memory_directory = function V1 -> "memories" | V2 -> "memories_v2"

let memory_resources_suffix =
  "extensions/external_agent_import/resources"

(* Only projects with a recorded cwd are importable; missing and
   unscoped selections fail per project at stage [memory_import]
   while scoped siblings succeed.  The detected item itself
   carries cwd = null and the scoped project names. *)
type memory_project = { name : string; cwd : string option }

let memory_import_partition selected projects =
  List.partition_map
    (fun name ->
      match
        List.find_opt (fun p -> p.name = name) projects
      with
      | Some { cwd = Some _; _ } -> Left name
      | _ -> Right (name, "memory_import"))
    selected

(* Imported files land in the v2 resources tree always, and in
   the legacy tree only under expect_legacy; scope.json records
   exactly {"cwd": <project cwd>}. *)
let memory_import_targets ~expect_legacy =
  if expect_legacy then [ V2; V1 ] else [ V2 ]

let memory_scope_fields cwd = [ ("cwd", cwd) ]

(* Phase-2 consolidation watermark advances for v2 always and
   for v1 only when the legacy copy was written. *)
let memory_phase2_watermark_positive ~expect_legacy = function
  | V2 -> true
  | V1 -> expect_legacy

(* After a successful import the memory item is no longer
   detected; when the source project disappears, re-import
   cleans both resource trees and the baseline diff reports the
   three files deleted. *)
let memory_redetected ~already_imported ~source_present =
  (not already_imported) || not source_present

let memory_cleanup_files project =
  List.map
    (fun file ->
      Printf.sprintf "%s/%s/%s" memory_resources_suffix project file)
    [ "MEMORY.md"; "release-process.md"; "scope.json" ]

(* Failure classification carried into the completed
   notification and the analytics failure event.  Analytics
   params never carry raw_errors or the raw message. *)
type import_failure = {
  failure_stage : string;
  error_type : string;
  sub_error_type : string option;
}

let session_missing_failure =
  {
    failure_stage = "session_missing";
    error_type = "session_missing";
    sub_error_type = Some "session_not_detected";
  }

let session_config_failure =
  {
    failure_stage = "session_persist";
    error_type = "session_persist";
    sub_error_type =
      Some "failed_to_load_session_config_invalid_data";
  }

let plugin_not_found_failure =
  {
    failure_stage = "plugin_import";
    error_type = "plugin_not_found";
    sub_error_type = None;
  }

let analytics_complete_event = "codex_onboarding_external_agent_import_complete"
let analytics_failure_event = "codex_onboarding_external_agent_import_failure"

let analytics_event_fields ~import_id ~source ~provider_id ~item_type
    ~success_count ~failed_count =
  [
    ("import_id", import_id);
    ("source", source);
    ("provider_id", provider_id);
    ("type", item_type_wire item_type);
    ("success_count", string_of_int success_count);
    ("failed_count", string_of_int failed_count);
  ]

let analytics_failure_fields ~import_id ~source ~provider_id ~item_type
    failure =
  [
    ("import_id", import_id);
    ("source", source);
    ("provider_id", provider_id);
    ("type", item_type_wire item_type);
    ("failure_stage", failure.failure_stage);
    ("error_type", failure.error_type);
  ]
  @ (match failure.sub_error_type with
     | Some sub -> [ ("sub_error_type", sub) ]
     | None -> [])

(* Plugins reinstall only from known marketplaces: a known
   marketplace entry installs (installed + enabled, local
   version from its manifest); an unknown plugin id fails with
   plugin_not_found and its analytics identity splits at '@'. *)
let plugin_import_outcome ~known_marketplaces plugin_id =
  match String.index_opt plugin_id '@' with
  | None -> Error plugin_not_found_failure
  | Some at ->
      let marketplace =
        String.sub plugin_id (at + 1)
          (String.length plugin_id - at - 1)
      in
      if List.mem marketplace known_marketplaces then Ok plugin_id
      else Error plugin_not_found_failure

let plugin_analytics_identity plugin_id =
  match String.index_opt plugin_id '@' with
  | Some at ->
      ( plugin_id,
        String.sub plugin_id 0 at,
        String.sub plugin_id (at + 1)
          (String.length plugin_id - at - 1) )
  | None -> (plugin_id, plugin_id, "")

(* Imported session rollout: source timestamps, title/preview
   and originator are preserved, the model provider is the
   destination provider, and the history is a control turn plus
   the imported turn (user, agent, follow-up user). *)
type imported_session = {
  title : string;
  preview : string;
  name : string option;
  model_provider : string;
  originator : string;
  created_at : int;
  updated_at : int;
  recency_at : int option;
  turn_item_counts : int list;
}

let imported_session_projection ~title ~destination_provider
    ~originator ~created_at ~updated_at =
  {
    title;
    preview = title;
    name = Some title;
    model_provider = destination_provider;
    originator;
    created_at;
    updated_at;
    recency_at = Some updated_at;
    turn_item_counts = [ 1; 3 ];
  }

(* Secondary-source end-to-end: one sessions item and one
   plugins item; the imported thread keeps the project cwd and
   first-request preview with no name, the plugin is installed
   and enabled at its manifest version. *)
let secondary_import_item_types = [ `Sessions; `Plugins ]

(* Import never initializes required MCP servers, accepts a
   detected session payload after a restart (detection state is
   not required to be in memory), and skips a session version
   that was already imported: re-import keeps one thread. *)
let import_initializes_required_mcp = false

let session_import_decision ~already_imported_version
    ~detected_in_this_process:_ =
  if already_imported_version then `Skip_already_imported
  else `Import

(* Completion is sent only after pending plugin imports finish;
   a sync-only import completes immediately. *)
let completion_ready ~pending_plugins = pending_plugins = 0

(* A huge imported session compacts before the first follow-up:
   the first model request carries the compact prompt and not
   the follow-up; the second carries summary + follow-up. *)
let follow_up_requests ~over_compact_limit ~compact_prompt ~summary
    ~follow_up =
  if over_compact_limit then
    [ [ compact_prompt ]; [ summary; follow_up ] ]
  else [ [ follow_up ] ]

(* ---- external-agent import sync ---- *)

(* Continuation sync decision.  A backgrounded session imports
   only its continuation; a cold exact-prefix target appends the
   suffix to the same thread and checkpoints; every other
   changed shape defers without checkpointing (ledger bytes
   unchanged, item still detected, history untouched). *)
type sync_target =
  | No_target
  | Backgrounded_continuation
  | Cold_exact_prefix
  | Active_target
  | Cold_diverged
  | Hash_changed_equal_transcript
  | Ambiguous_legacy_targets

type sync_outcome =
  | Import_new
  | Import_continuation_only
  | Append_suffix_and_checkpoint
  | Defer_without_checkpoint

let sync_decision = function
  | No_target -> Import_new
  | Backgrounded_continuation -> Import_continuation_only
  | Cold_exact_prefix -> Append_suffix_and_checkpoint
  | Active_target | Cold_diverged | Hash_changed_equal_transcript
  | Ambiguous_legacy_targets ->
      Defer_without_checkpoint

let sync_checkpoints = function
  | Append_suffix_and_checkpoint | Import_new
  | Import_continuation_only ->
      true
  | Defer_without_checkpoint -> false

let sync_still_detected outcome =
  outcome = Defer_without_checkpoint

(* The import marker appears exactly once in the projected
   history however many syncs appended suffixes. *)
let marker_count history =
  List.length (List.filter (fun (_, text) -> text = import_marker) history)

let projected_history imported suffix =
  imported @ suffix

(* ---- thread/delete ---- *)

let active_writer_message thread_id =
  Printf.sprintf "thread %s already has an active writer" thread_id

let not_persisted_message thread_id =
  Printf.sprintf
    "thread is not persisted and cannot be deleted: %s" thread_id

let fork_reference_message thread_id =
  Printf.sprintf
    "cannot delete thread %s: forked history still references it"
    thread_id

(* Preflight order: ephemeral, paginated active writer, external
   fork reference (wins over the backend receipt error), image
   preflight.  Any preflight failure deletes nothing and a
   loaded thread stays loaded. *)
type delete_preflight = {
  ephemeral : bool;
  paginated_writer_owned_elsewhere : bool;
  external_fork_reference : bool;
  image_preflight_ok : bool;
}

let delete_preflight ~thread_id p =
  if p.ephemeral then
    Error (invalid_request_code, not_persisted_message thread_id)
  else if p.paginated_writer_owned_elsewhere then
    Error (invalid_request_code, active_writer_message thread_id)
  else if p.external_fork_reference then
    Error (invalid_request_code, fork_reference_message thread_id)
  else if not p.image_preflight_ok then
    Error
      ( internal_error_code,
        "failed to preflight thread images for deletion" )
  else Ok ()

(* A live persisted thread whose rollout does not exist yet is
   deletable; only ephemeral threads are not persisted. *)
let live_thread_deletable ~ephemeral ~rollout_exists:_ =
  not ephemeral

(* Backend acknowledgment is required only when the
   backend-first delete feature is enabled; a failed receipt
   leaves rollout and index rows intact. *)
let delete_outcome ~receipts_enabled ~acknowledged =
  if receipts_enabled && not acknowledged then
    Error (internal_error_code, receipt_error_message)
  else Ok ()

(* Receipt eligibility: only threads owned by the deleting user
   are listed, sorted by id, and every attempt batch carries
   the same eligible set under one shared deadline (the retry
   does not get a fresh deadline). *)
let receipt_eligible ~deleting_user threads =
  threads
  |> List.filter (fun (_, owner) -> owner = deleting_user)
  |> List.map fst
  |> List.sort String.compare

let receipt_batches ~attempts eligible =
  List.init attempts (fun _ -> eligible)

let receipt_deadline_shared = true

(* Deletion order: spawned descendants post-order (grandchild,
   child, parent); siblings in reverse id order, parent last.
   One thread/deleted notification per deleted thread, in
   deletion order. *)
let rec delete_order edges root =
  let children =
    edges
    |> List.filter (fun (parent, _) -> parent = root)
    |> List.map snd
    |> List.sort String.compare
    |> List.rev
  in
  List.concat_map (delete_order edges) children @ [ root ]

(* Message boards: persisted boards are removed even with the
   agent feature disabled.  The guardian board is removed only
   when guardian is enabled; deleting a child never deletes a
   board owned by its surviving parent.  A disabled guardian
   storage path is not touched at all. *)
let board_removed ~board_owner ~deleted_ids ~guardian_board
    ~guardian_enabled =
  List.mem board_owner deleted_ids
  && ((not guardian_board) || guardian_enabled)

(* Corrupt-board recovery: only a corrupt database file is
   backed up (one backup under db-backups, corrupt bytes
   preserved) and recreated with a deleted_boards row; an
   ordinary open failure is -32603, leaves storage and thread
   intact, and agent-board cleanup runs first so its failure
   leaves guardian evidence untouched. *)
type board_state = Board_ok | Board_corrupt | Board_open_failure

let board_delete_outcome = function
  | Board_ok -> `Cleaned
  | Board_corrupt -> `Recovered_with_backup
  | Board_open_failure -> `Error internal_error_code

let board_cleanup_order = [ "agent_message_board"; "guardian" ]

(* Saved side chats: cleanup is valid only for its parent.  A
   moved rollout whose fork parent differs overrides the stale
   attachment ("outside the TUI sidebar"); if sqlite cleanup
   fails after the parent's images are released, the child
   attachment still proves the retry valid. *)
let side_chat_cleanup ~parent_id ~attached_parent_id
    ~rollout_fork_parent_id =
  let effective_parent =
    match rollout_fork_parent_id with
    | Some fork_parent -> Some fork_parent
    | None -> attached_parent_id
  in
  if effective_parent = Some parent_id then Ok ()
  else
    Error
      "saved side chat is outside the TUI sidebar for this thread"

let side_chat_retry_valid ~attachment_present = attachment_present

let delete_state_failure_message = "failed to delete thread state"

(* ---- projects ---- *)

type project_sort_key = Position | Recency_at
type sort_direction = Asc | Desc

(* sortDirection requires sortKey (-32602); defaults: position
   asc, recencyAt desc.  Limit clamps to [1, max]. *)
let project_list_sort ~sort_key ~sort_direction =
  match (sort_key, sort_direction) with
  | None, Some _ -> Error (invalid_params_code, "sortDirection requires sortKey")
  | None, None -> Ok (Position, Asc)
  | Some Position, None -> Ok (Position, Asc)
  | Some Recency_at, None -> Ok (Recency_at, Desc)
  | Some key, Some direction -> Ok (key, direction)

let project_list_limit ~default_limit ~max_limit = function
  | None -> default_limit
  | Some limit -> max 1 (min max_limit limit)

type project = {
  id : string;
  name : string;
  roots : string list;
  metadata : (string * string) list;
  created_at : int;
  updated_at : int;
  recency_at : int option;
  position : int;
}

(* Recency is the newest non-archived member thread's recency;
   empty (or all-archived) projects have null recency and sort
   last under recencyAt in either direction. *)
let project_recency member_recencies =
  List.fold_left
    (fun acc -> function
      | Some r -> (
          match acc with
          | Some best -> Some (max best r)
          | None -> Some r)
      | None -> acc)
    None member_recencies

let sort_projects ~sort_key ~direction projects =
  let by_position a b = compare a.position b.position in
  let sorted =
    match sort_key with
    | Position -> List.sort by_position projects
    | Recency_at ->
        let with_recency, empty =
          List.partition (fun p -> p.recency_at <> None) projects
        in
        let cmp a b =
          match (a.recency_at, b.recency_at) with
          | Some x, Some y ->
              if direction = Desc then compare y x else compare x y
          | _ -> by_position a b
        in
        List.sort cmp with_recency
        @ List.sort by_position empty
  in
  match (sort_key, direction) with
  | Position, Desc -> List.rev sorted
  | _ -> sorted

(* Cursor pagination over the sorted order; a cursor minted
   under another sort key is invalid (-32602). *)
let project_page ~sort_key projects ~cursor ~limit =
  let start =
    match cursor with
    | None -> Ok 0
    | Some (key, index) ->
        if key <> sort_key then
          Error (invalid_params_code, "invalid cursor")
        else Ok index
  in
  match start with
  | Error _ as e -> e
  | Ok start ->
      let rec drop n = function
        | [] -> []
        | _ :: rest when n > 0 -> drop (n - 1) rest
        | items -> items
      in
      let rest = drop start projects in
      let page, remaining =
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | item :: tail ->
              if n = 0 then (List.rev acc, item :: tail)
              else take (n - 1) (item :: acc) tail
        in
        take limit [] rest
      in
      let next_cursor =
        if remaining = [] then None
        else Some (sort_key, start + List.length page)
      in
      Ok (page, next_cursor)

let project_not_found id =
  (invalid_params_code, Printf.sprintf "project not found: %s" id)

(* Name is trimmed and must not be empty; idempotencyKey must
   be non-blank and at most 512 bytes; roots must be absolute
   and unique logically and after resolution. *)
let validate_project_name name =
  let trimmed = String.trim name in
  if trimmed = "" then
    Error (invalid_params_code, "project name must not be empty")
  else Ok trimmed

let validate_idempotency_key key =
  if String.trim key = "" then
    Error (invalid_params_code, "idempotencyKey must not be empty")
  else if String.length key > 512 then
    Error
      (invalid_params_code, "idempotencyKey must be at most 512 bytes")
  else Ok key

let validate_project_roots roots =
  let rec go seen = function
    | [] -> Ok (List.rev seen)
    | root :: rest ->
        if root = "" || root.[0] <> '/' then
          Error
            ( invalid_params_code,
              Printf.sprintf "invalid project root: %s" root )
        else if List.mem root seen then
          Error
            ( invalid_params_code,
              Printf.sprintf "duplicate project root: %s" root )
        else go (root :: seen) rest
  in
  go [] roots

(* Create/import idempotency: replaying the same key returns
   the same project with no second project/changed
   notification. *)
let create_outcome ~existing_key ~key =
  if existing_key = Some key then `Replayed else `Created

(* Update notifies project/changed (updated) only when a field
   actually changed; move notifies only when the position
   changed; delete notifies deleted, then thread/project/
   updated (null) for affected active threads. *)
let update_notifies ~changed = changed
let move_notifies ~moved = moved

let delete_notifications ~project_id ~affected_thread_ids =
  (project_changed_notification, project_id, "deleted")
  :: List.map
       (fun thread_id ->
         (thread_project_updated_notification, thread_id, "null"))
       affected_thread_ids

(* Import is atomic and notifies after commit, in order:
   project/changed (created) then thread/project/updated per
   thread, all before the response.  Duplicate thread ids and
   ephemeral threads reject the whole import (-32602) with no
   project created. *)
let import_notifications ~project_id ~thread_ids =
  (project_changed_notification, project_id, "created")
  :: List.map
       (fun thread_id ->
         (thread_project_updated_notification, thread_id, project_id))
       thread_ids

let validate_import_threads threads =
  let ids = List.map fst threads in
  if List.length ids <> List.length (List.sort_uniq String.compare ids)
  then Error (invalid_params_code, "duplicate thread id in project import")
  else if List.exists snd threads then
    Error
      (invalid_params_code, "ephemeral threads cannot be assigned to a project")
  else Ok ids

(* Assignment: persistent and ephemeral threads can start in a
   project and forks inherit it (persistent and ephemeral
   children alike); a project deleted before the thread's first
   durable persistence is dropped from the thread. *)
let fork_project_id parent_project_id = parent_project_id

let persisted_project_id ~project_deleted_before_persistence
    project_id =
  if project_deleted_before_persistence then None else project_id

(* Without sqlite state the project surface is unavailable
   (-32601) and thread/start drops the assignment instead of
   failing the thread; metadata project assignment errors are
   -32600 and leave gitInfo untouched. *)
let project_store_error ~operation =
  ( method_not_found_code,
    Printf.sprintf "%s is unavailable without sqlite state" operation )

let sqlite_less_assignment project_id =
  ignore project_id;
  None
