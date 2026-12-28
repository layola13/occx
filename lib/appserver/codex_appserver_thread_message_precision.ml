(* Thread processor / message processor precision bodies (T8
   appserver): the two largest app-server dispatch bodies that
   earlier rounds registered only at arm granularity --
   thread_processor.rs helper semantics (pending metadata
   staging, resume override mismatch collection, persisted
   resume merge, dynamic tool validation, list filters,
   pagination cursors, stored-thread conversion, thread-store
   error mapping) and message_processor.rs semantics
   (obsolete-field rejection, connection session state,
   initialize gating, turn admission classes, serialization
   queueing, connection lifecycle ordering, and the full
   200-arm initialized-request routing table).  Transcribed as
   executable pure folds / decision functions / ordered plans:
   nothing spawns a thread, opens a rollout, takes a permit,
   or runs a login/dialogue flow (12h hard rule to
   2026-12-24 07:36 CST); live execution and differential
   execution stay deferred past the hard rule.  All 1:1 first,
   masking later (user rule): upstream constants and wordings
   in scope are copied verbatim into code; no credential
   value exists in this surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Thread_processor_surface / Pending_metadata /
     Resume_mismatches / Persisted_resume_merge /
     Dynamic_tool_validation / Thread_list_filters /
     Pagination_cursors / Stored_thread_conversion /
     Thread_store_errors
                        app-server/src/request_processors/
                        thread_processor.rs (7,333 lines)
   - Message_gates / Connection_session /
     Message_lifecycle / Dispatch_routing
                        app-server/src/message_processor.rs
                        (2,238 lines)
   - Thread_processor_tests
                        request_processors/
                        thread_processor_tests.rs (1,823)
   - Differential_scan / Precision / Filename_scan

   Reuse (iron rule, CONTRACT section 6, copy-style only, no
   dune dependency on ocaml_opencode_lib): Codex_json/
   Codex_rpc (ococ lib/json.ml accessor shape, lib/mcp.ml +
   lib/acp.ml framing ancestry); Codex_appserver_thread_
   daemon_remote string helpers (starts_with/contains_sub/
   trim).  ococ has no app-server thread/message processor,
   so those bodies are new writes over the reused shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let starts_with = H.starts_with
let contains_sub = H.contains_sub
let trim = H.trim

(* ---------------------------------------------------------------- *)
(* Thread_processor_surface: constants, processor fields, targets.   *)
(* ---------------------------------------------------------------- *)

module Thread_processor_surface = struct
  let thread_list_max_filter_ids = 100

  let paginated_full_history_deprecation_summary =
    "Full-history hydration is deprecated for paginated threads; use \
     `excludeTurns: true`, then page with `thread/turns/list` and \
     `thread/items/list`."

  let paginated_thread_read_deprecation_summary =
    "Full-history hydration is deprecated for paginated threads; omit \
     `includeTurns` or set it to `false`, then page with \
     `thread/turns/list` and `thread/items/list`."

  let max_stream_search_term_bytes = 64 * 1024

  (* ThreadSearchDelivery: FinalOnly answers once at the end;
     Streaming emits progress then the same final payload under
     the stream response variant. *)
  let search_delivery_variants = [ "FinalOnly"; "Streaming" ]

  (* ThreadRequestProcessor fields in declaration order; the
     processor is Clone over Arc handles, so every clone shares
     the same managers, store, and outgoing sender. *)
  let processor_fields =
    [ "turn_cache"; "auth_manager"; "thread_manager"; "outgoing";
      "arg0_paths"; "config"; "config_manager"; "thread_store";
      "pending_thread_unloads"; "thread_state_manager";
      "thread_watch_manager"; "thread_list_state_permit";
      "thread_goal_processor"; "state_db"; "log_db";
      "background_tasks"; "sample_responses"; "skills_watcher";
      "turn_cost_worker"; "initial_config_warnings" ]

  (* ThreadResumeTarget: a client resume attaches the named
     connection request; daemon recovery restores a cold
     runtime and carries the interrupted turn, if any. *)
  let resume_target_variants = [ "Client"; "DaemonRecovery" ]

  (* RunningThreadResumeResult: Handled delegates to the loaded
     thread and waits on its oneshot; NotRunning may carry the
     history-bearing stored probe so cold resume does not
     re-read the rollout; NeedsExclusive means ownership moved
     and exclusive list ordering is required. *)
  let running_resume_variants =
    [ "Handled"; "NotRunning"; "NeedsExclusive" ]

  (* Public entry points in source order (thin wrappers that
     box the inner future or map the response). *)
  let public_entry_points =
    [ "thread_start"; "thread_unsubscribe"; "thread_resume";
      "thread_fork"; "thread_sample"; "thread_revert";
      "thread_archive"; "thread_increment_elicitation";
      "thread_decrement_elicitation"; "thread_set_name";
      "thread_metadata_update"; "thread_section_move";
      "thread_memory_mode_set"; "memory_reset";
      "thread_unarchive"; "thread_compact_start";
      "thread_background_terminals_clean";
      "thread_background_terminals_list";
      "thread_background_terminals_terminate"; "thread_list";
      "thread_search"; "thread_search_occurrences";
      "thread_loaded_list"; "thread_read"; "thread_turns_list";
      "thread_metadata_list"; "thread_items_list";
      "thread_items_read"; "thread_image_read";
      "thread_timeline_list"; "thread_shell_command";
      "thread_approve_guardian_denied_action";
      "conversation_summary" ]

  (* ResumeRetryState: prepared config is cached across the
     retry; upgrade() sets force_exclusive BEFORE awaiting the
     permit upgrade, so a failed upgrade still forces the
     exclusive path on the next attempt. *)
  let resume_retry_fields =
    [ "prepared_config"; "force_exclusive"; "held_permit" ]

  let resume_config_state_fields =
    [ "history_cwd"; "workspace_roots"; "persisted_metadata";
      "persisted_settings" ]

  (* ResumeConfigState is PartialEq over exactly those four
     persisted inputs: the inputs that can change while loading
     configuration without the metadata permit.  A changed
     state invalidates the prepared config. *)
  let resume_config_state_equal a b = a = b

  let thread_revert_snapshot_fields =
    [ "config"; "settings"; "client_mcp_extensions" ]
end

(* ---------------------------------------------------------------- *)
(* Pending_metadata: stage/remove staged thread metadata.            *)
(* ---------------------------------------------------------------- *)

module Pending_metadata = struct
  (* stage_pending_thread_metadata: an empty patch stages
     nothing and reserves no id.  Otherwise a fresh thread id
     is reserved first, then the patch is staged under it. *)
  let stage_plan ~patch_empty =
    if patch_empty then `No_stage
    else `Reserve_id_then_stage

  (* Error mapping is by store error kind, not by operation:
     Unsupported is method-not-found naming the operation and
     the missing sqlite state; InvalidRequest passes its
     message through as invalid-request; everything else is
     internal with the operation named. *)
  let stage_error ~operation ~kind ~message =
    match kind with
    | "Unsupported" ->
        ( "method_not_found",
          operation ^ " is unavailable without sqlite state" )
    | "InvalidRequest" -> ("invalid_request", message)
    | _ ->
        ( "internal_error",
          "failed to stage " ^ operation ^ " metadata: " ^ message )

  (* remove_pending_thread_metadata: None is a no-op; a removal
     failure only warns, it never fails the caller. *)
  let remove_plan = function
    | None -> `No_op
    | Some _ -> `Remove_warn_on_error

  let remove_warn thread_id error =
    "failed to remove staged thread metadata for " ^ thread_id
    ^ ": " ^ error

  (* native_runtime_workspace_roots: every root must already
     be absolute (relative roots are invalid-request naming
     the root); conversion failures are invalid-request with
     the conversion error; survivors go through
     resolve_runtime_workspace_roots (dedup/order rules live
     in core).  The first bad root wins (collect short-
     circuits in order). *)
  let native_roots roots =
    let rec go = function
      | [] -> Ok []
      | root :: rest ->
          if not (starts_with "/" root) then
            Error
              ("invalid runtimeWorkspaceRoots: path is not absolute: "
              ^ root)
          else
            match go rest with
            | Error _ as e -> e
            | Ok tail -> Ok (root :: tail)
    in
    go roots

  let native_roots_conversion_error err =
    "invalid runtimeWorkspaceRoots: " ^ err
end

(* ---------------------------------------------------------------- *)
(* Resume_mismatches: collect_resume_override_mismatches order.      *)
(* ---------------------------------------------------------------- *)

module Resume_mismatches = struct
  (* Checks run in this exact order and ALL mismatches are
     collected (no early return except the runtime roots
     validation error, which propagates as invalid-request). *)
  let check_order =
    [ "model"; "model_provider"; "service_tier"; "cwd";
      "runtime_workspace_roots"; "approval_policy";
      "approvals_reviewer"; "sandbox"; "permissions";
      "personality"; "config"; "base_instructions";
      "developer_instructions" ]

  let model_mismatch ~requested ~active =
    if requested = active then None
    else
      Some ("model requested=" ^ requested ^ " active=" ^ active)

  let provider_mismatch ~requested ~active =
    if requested = active then None
    else
      Some
        ("model_provider requested=" ^ requested ^ " active=" ^ active)

  (* service_tier: a requested tier of None-inside-Some means
     "default" for the comparison against the selected tier,
     but the message prints the requested Debug form and the
     snapshot tier Debug form. *)
  let service_tier_requested_label = function
    | None -> "default"
    | Some tier -> tier

  let service_tier_mismatch ~requested ~selected ~snapshot_debug
      ~requested_debug =
    if Some (service_tier_requested_label requested) = selected then
      None
    else
      Some
        ("service_tier requested=" ^ requested_debug ^ " active="
        ^ snapshot_debug)

  let cwd_mismatch ~requested ~active =
    if requested = active then None
    else Some ("cwd requested=" ^ requested ^ " active=" ^ active)

  (* sandbox: the active side is the legacy label of the
     permission profile at the snapshot cwd.  DangerFullAccess
     matches BOTH danger-full-access and external-sandbox;
     the other two modes match only their own label. *)
  let sandbox_matches ~requested ~active_label =
    match requested with
    | "ReadOnly" -> active_label = "read-only"
    | "WorkspaceWrite" -> active_label = "workspace-write"
    | "DangerFullAccess" ->
        active_label = "danger-full-access"
        || active_label = "external-sandbox"
    | _ -> false

  let sandbox_mismatch ~requested_debug ~active_label ~requested =
    if sandbox_matches ~requested ~active_label then None
    else
      Some
        ("sandbox requested=" ^ requested_debug ^ " active="
        ^ active_label)

  (* permissions/config/base/developer overrides are reported
     as ignored-while-running whenever present, regardless of
     whether they equal the active values.  permissions also
     prints the active profile Debug form. *)
  let permissions_mismatch active_debug =
    "permissions override was provided and ignored while running; \
     active=" ^ active_debug

  let ignored_overrides =
    [ ("config", "config overrides were provided and ignored while running");
      ( "base_instructions",
        "baseInstructions override was provided and ignored while running" );
      ( "developer_instructions",
        "developerInstructions override was provided and ignored while \
         running" ) ]

  let approval_mismatch ~requested_debug ~active_debug =
    if requested_debug = active_debug then None
    else
      Some
        ("approval_policy requested=" ^ requested_debug ^ " active="
        ^ active_debug)

  let reviewer_mismatch ~requested_debug ~active_debug =
    if requested_debug = active_debug then None
    else
      Some
        ("approvals_reviewer requested=" ^ requested_debug ^ " active="
        ^ active_debug)

  let personality_mismatch ~requested_debug ~active_debug =
    if Some requested_debug = active_debug then None
    else
      Some
        ("personality requested=" ^ requested_debug ^ " active="
        ^ (match active_debug with None -> "None" | Some d -> "Some(" ^ d ^ ")"))

  let roots_mismatch ~requested_debug ~active_debug =
    if requested_debug = active_debug then None
    else
      Some
        ("runtime_workspace_roots requested=" ^ requested_debug
        ^ " active=" ^ active_debug)
end

(* ---------------------------------------------------------------- *)
(* Persisted_resume_merge: merge_persisted_resume_metadata + gates.  *)
(* ---------------------------------------------------------------- *)

module Persisted_resume_merge = struct
  (* has_model_resume_override: typesafe model OR provider, or
     a raw override key model/model_provider, OR a raw
     model_reasoning_effort key.  Reasoning effort alone counts
     as a model override for the merge gate. *)
  let has_model_override ~typesafe_model ~typesafe_provider ~raw_keys =
    typesafe_model || typesafe_provider
    || List.mem "model" raw_keys
    || List.mem "model_provider" raw_keys
    || List.mem "model_reasoning_effort" raw_keys

  (* has_permission_override: typesafe sandbox_mode /
     permission_profile / default_permissions, or raw
     sandbox_mode / default_permissions keys.  A raw
     permission_profile key does NOT count. *)
  let has_permission_override ~typesafe_sandbox ~typesafe_profile
      ~typesafe_default_permissions ~raw_keys =
    typesafe_sandbox || typesafe_profile || typesafe_default_permissions
    || List.mem "sandbox_mode" raw_keys
    || List.mem "default_permissions" raw_keys

  (* Merge order: provider is filled from persisted metadata
     FIRST and unconditionally on the model gate -- model and
     reasoning overrides do not imply a provider change -- as
     long as neither typesafe nor raw provider is set.  Only
     then does has_model_override short-circuit the model and
     reasoning-effort fill. *)
  let merge_plan ~typesafe_provider_set ~raw_keys ~has_model_override
      ~persisted_reasoning_effort =
    let fill_provider =
      (not typesafe_provider_set)
      && not (List.mem "model_provider" raw_keys)
    in
    if has_model_override then
      (fill_provider, false, false)
    else
      (fill_provider, true, persisted_reasoning_effort)

  (* Reasoning effort is written as a raw string override
     under model_reasoning_effort, creating the raw map if
     absent; model is written typesafe. *)
  let reasoning_effort_raw_key = "model_reasoning_effort"

  (* apply_persisted_permission_profile: any permission
     override skips everything.  Otherwise the persisted
     profile id is always applied; the unnamed profile body is
     applied only when no raw sandbox_workspace_write key (or
     dotted subkey) is present. *)
  let apply_profile_plan ~has_permission_override ~raw_keys =
    if has_permission_override then (false, false)
    else
      let sandbox_write_key =
        List.exists
          (fun key ->
            key = "sandbox_workspace_write"
            || starts_with "sandbox_workspace_write." key)
          raw_keys
      in
      (true, not sandbox_write_key)

  (* normalize_thread_list_cwd_filters: One becomes a
     singleton, Many keeps order; each entry resolves relative
     to the server cwd; the first failure is invalid-params
     naming the ORIGINAL filter text, not the resolved path. *)
  let cwd_filter_error ~original ~err =
    "invalid thread/list cwd filter `" ^ original ^ "`: " ^ err

  let cwd_filter_cardinality = function
    | `One _ -> 1
    | `Many cwds -> List.length cwds
end

(* ---------------------------------------------------------------- *)
(* Dynamic_tool_validation: validate_dynamic_tools verbatim.         *)
(* ---------------------------------------------------------------- *)

module Dynamic_tool_validation = struct
  let name_max_len = 128
  let namespace_max_len = 64
  let namespace_description_max_len = 1024
  let identifier_pattern = "^[a-zA-Z0-9_-]+$"

  let reserved_responses_namespaces =
    [ "api_tool"; "browser"; "computer"; "container"; "file_search";
      "functions"; "image_gen"; "multi_tool_use"; "python";
      "python_user_visible"; "submodel_delegator"; "terminal";
      "tool_search"; "web" ]

  (* Identifier check is bytewise ASCII alphanumeric / _ / -;
     an empty value passes the byte check (vacuous all) and is
     caught earlier by the empty-name check.  Pattern failure
     is reported before length; length counts CHARS, not
     bytes.  Errors escape the value with escape_default. *)
  let identifier_byte_ok c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '-'

  let validate_identifier ~value ~label ~max_len =
    let bytes_ok = ref true in
    String.iter
      (fun c -> if not (identifier_byte_ok c) then bytes_ok := false)
      value;
    if not !bytes_ok then
      Error
        (label ^ " must match " ^ identifier_pattern
        ^ " to match Responses API: " ^ String.escaped value)
    else if String.length value > max_len then
      Error
        (label ^ " must be at most " ^ string_of_int max_len
        ^ " characters to match Responses API: "
        ^ String.escaped value)
    else Ok ()

  (* Per-function order: empty (after trim) -> leading/trailing
     whitespace -> identifier -> reserved mcp/mcp__ -> duplicate
     in scope -> defer_loading requires namespace -> input
     schema parse.  Duplicate is checked BEFORE defer/schema,
     and the name is inserted into seen even if a later check
     fails (the whole validation aborts on first error). *)
  let function_check_order =
    [ "empty"; "whitespace"; "identifier"; "reserved_mcp";
      "duplicate"; "defer_requires_namespace"; "input_schema" ]

  let validate_function_name ~name ~namespace ~seen =
    let trimmed = trim name in
    if trimmed = "" then Error "dynamic tool name must not be empty"
    else if trimmed <> name then
      Error
        ("dynamic tool name has leading/trailing whitespace: "
        ^ String.escaped name)
    else
      match
        validate_identifier ~value:trimmed ~label:"dynamic tool name"
          ~max_len:name_max_len
      with
      | Error _ as e -> e
      | Ok () ->
          if trimmed = "mcp" || starts_with "mcp__" trimmed then
            Error ("dynamic tool name is reserved: " ^ trimmed)
          else if List.mem trimmed seen then
            Error
              (match namespace with
               | Some ns ->
                   "duplicate dynamic tool name in namespace " ^ ns
                   ^ ": " ^ trimmed
               | None -> "duplicate dynamic tool name: " ^ trimmed)
          else Ok trimmed

  let defer_error name =
    "deferred dynamic tool must include a namespace: " ^ name

  let schema_error ~name ~err =
    "dynamic tool input schema is not supported for " ^ name ^ ": "
    ^ err

  (* Namespace order: empty -> whitespace -> identifier ->
     description length -> reserved mcp/mcp__ -> reserved
     Responses namespace -> duplicate namespace -> at least
     one tool -> per-tool validation in a FRESH seen set (the
     same tool name in different namespaces is allowed; the
     top-level seen set is only for un-namespaced tools). *)
  let namespace_check_order =
    [ "empty"; "whitespace"; "identifier"; "description_length";
      "reserved_mcp"; "reserved_responses"; "duplicate";
      "nonempty_tools"; "per_tool" ]

  let validate_namespace_name ~name ~description_len ~seen_namespaces
      ~tool_count =
    let trimmed = trim name in
    if trimmed = "" then
      Error "dynamic tool namespace must not be empty"
    else if trimmed <> name then
      Error
        ("dynamic tool namespace has leading/trailing whitespace: "
        ^ String.escaped name)
    else
      match
        validate_identifier ~value:trimmed
          ~label:"dynamic tool namespace" ~max_len:namespace_max_len
      with
      | Error _ as e -> e
      | Ok () ->
          if description_len > namespace_description_max_len then
            Error
              ("dynamic tool namespace description must be at most "
              ^ string_of_int namespace_description_max_len
              ^ " characters")
          else if trimmed = "mcp" || starts_with "mcp__" trimmed then
            Error ("dynamic tool namespace is reserved: " ^ trimmed)
          else if List.mem trimmed reserved_responses_namespaces then
            Error
              ("dynamic tool namespace collides with a reserved \
                Responses API namespace: " ^ trimmed)
          else if List.mem trimmed seen_namespaces then
            Error ("duplicate dynamic tool namespace: " ^ trimmed)
          else if tool_count = 0 then
            Error
              ("dynamic tool namespace must contain at least one \
                tool: " ^ trimmed)
          else Ok trimmed
end

(* ---------------------------------------------------------------- *)
(* Thread_list_filters: ThreadListFilters + id parsing + overrides.  *)
(* ---------------------------------------------------------------- *)

module Thread_list_filters = struct
  let filter_fields =
    [ "account"; "model_providers"; "source_kinds"; "archived";
      "section_id"; "project_id"; "cwd_filters"; "search_term";
      "use_state_db_only"; "relation_filter"; "included_thread_ids";
      "excluded_thread_ids" ]

  (* section_id is Option<Option<String>>: outer None = no
     section filter, Some(None) = unsectioned only, Some(Some)
     = that section.  project_id is a clearable field with the
     same three-state shape. *)
  let section_filter_state = function
    | None -> `Unfiltered
    | Some None -> `Unsectioned_only
    | Some (Some _) -> `Section

  (* parse_thread_list_ids: the cap is checked BEFORE any id
     is parsed, so an over-cap list of garbage reports the
     cap, not the garbage.  kind is interpolated directly:
     "includedThreadIds accepts at most 100 entries" /
     "invalid included thread id: ...". *)
  let parse_ids_error ~kind ~count =
    if count > Thread_processor_surface.thread_list_max_filter_ids then
      Some
        (kind ^ "ThreadIds accepts at most "
        ^ string_of_int
            Thread_processor_surface.thread_list_max_filter_ids
        ^ " entries")
    else None

  let invalid_id_error ~kind ~err =
    "invalid " ^ kind ^ " thread id: " ^ err

  (* build_thread_config_overrides: permissions lands in
     default_permissions (not permission_profile); cwd becomes
     a PathBuf verbatim; runtime roots become workspace_roots;
     approval/reviewer/sandbox convert to core forms; the
     linux sandbox exe always comes from arg0_paths; every
     other ConfigOverrides field is Default. *)
  let config_override_mapping =
    [ ("model", "model"); ("model_provider", "model_provider");
      ("service_tier", "service_tier"); ("cwd", "cwd:PathBuf");
      ("runtime_workspace_roots", "workspace_roots");
      ("permissions", "default_permissions");
      ("approval_policy", "approval_policy:to_core");
      ("approvals_reviewer", "approvals_reviewer:to_core");
      ("sandbox", "sandbox_mode:to_core");
      ("arg0_paths.codex_linux_sandbox_exe",
       "codex_linux_sandbox_exe");
      ("base_instructions", "base_instructions");
      ("developer_instructions", "developer_instructions");
      ("personality", "personality") ]

  (* normalize_thread_metadata_git_field: Some(Some(v)) trims
     and rejects empty-after-trim naming the field; Some(None)
     (explicit clear) and None (absent) pass through distinct. *)
  let normalize_git_field ~name = function
    | None -> Ok None
    | Some None -> Ok (Some None)
    | Some (Some value) ->
        let value = trim value in
        if value = "" then Error (name ^ " must not be empty")
        else Ok (Some (Some value))

  (* send_deprecation_notice: paginated full-history requests
     get the summary matching the entry point (resume/read
     wording differs: excludeTurns vs includeTurns). *)
  let deprecation_summary = function
    | `Full_history ->
        Thread_processor_surface.paginated_full_history_deprecation_summary
    | `Thread_read ->
        Thread_processor_surface.paginated_thread_read_deprecation_summary
end

(* ---------------------------------------------------------------- *)
(* Pagination_cursors: turns/items/search limits + cursor algebra.   *)
(* ---------------------------------------------------------------- *)

module Pagination_cursors = struct
  let turns_default_limit = 25
  let turns_max_limit = 100
  let items_default_limit = 25
  let items_max_limit = 100
  let search_occurrences_default_limit = 50
  let search_occurrences_max_limit = 250

  (* thread_turns_page_size: absent -> 25; present clamps into
     [1, 100], so limit 0 means 1, not empty. *)
  let clamp_limit ~default ~max:maximum = function
    | None -> default
    | Some value -> max 1 (min maximum value)

  let turns_page_size limit =
    clamp_limit ~default:turns_default_limit ~max:turns_max_limit limit

  (* ThreadTurnsCursor serializes camelCase JSON
     {turnId, includeAnchor}; parse failure echoes the whole
     cursor back: "invalid cursor: {cursor}".  Serialize
     failure is internal "failed to serialize cursor: {err}". *)
  let cursor_fields = [ "turnId"; "includeAnchor" ]
  let parse_cursor_error cursor = "invalid cursor: " ^ cursor

  let serialize_cursor_error err =
    "failed to serialize cursor: " ^ err

  (* paginate_thread_turns: empty input short-circuits BEFORE
     cursor parsing, so a garbage cursor on an empty thread
     is not an error.  A parsed anchor missing from the turns
     is invalid-request.  Asc keeps index >= anchor (or >
     without include); Desc reverses first, then keeps index
     <= anchor (or <).  backwards_cursor is the FIRST page
     turn with include_anchor=true; next_cursor exists only
     when more remain and is the LAST page turn with
     include_anchor=false. *)
  let anchor_missing_error =
    "invalid cursor: anchor turn is no longer present"

  let paginate_ids ~ids ~anchor ~include_anchor ~limit ~descending =
    if ids = [] then Ok ([], None, None)
    else
      let page_size = turns_page_size limit in
      let indexed = List.mapi (fun i id -> (i, id)) ids in
      let anchor_index =
        match anchor with
        | None -> None
        | Some anchor_id ->
            let rec find = function
              | [] -> None
              | (i, id) :: _ when id = anchor_id -> Some i
              | _ :: rest -> find rest
            in
            find indexed
      in
      if anchor <> None && anchor_index = None then
        Error anchor_missing_error
      else
        let kept =
          match (descending, anchor_index) with
          | false, None -> indexed
          | false, Some ai ->
              List.filter
                (fun (i, _) -> if include_anchor then i >= ai else i > ai)
                indexed
          | true, None -> List.rev indexed
          | true, Some ai ->
              List.filter
                (fun (i, _) -> if include_anchor then i <= ai else i < ai)
                (List.rev indexed)
        in
        let more = List.length kept > page_size in
        let rec take n = function
          | [] -> []
          | _ when n <= 0 -> []
          | x :: rest -> x :: take (n - 1) rest
        in
        let page = take page_size kept in
        let backwards =
          match page with [] -> None | (_, id) :: _ -> Some (id, true)
        in
        let next =
          if not more then None
          else
            match List.rev page with
            | [] -> None
            | (_, id) :: _ -> Some (id, false)
        in
        Ok (List.map snd page, next, backwards)

  (* thread_backwards_cursor_for_sort_key: section position
     cursors are "{position}|{thread_id}" with position +/-1
     by direction (checked: overflow/underflow yields None,
     as does a missing position).  Timestamp cursors offset
     by one millisecond toward the opposite direction so the
     reverse query includes the anchor, formatted RFC3339
     millis with Z. *)
  let section_cursor ~position ~thread_id ~descending =
    match position with
    | None -> None
    | Some position ->
        let adjusted =
          if descending then position - 1 else position + 1
        in
        if (descending && position = min_int)
           || ((not descending) && position = max_int)
        then None
        else Some (string_of_int adjusted ^ "|" ^ thread_id)

  let timestamp_cursor_offset_ms ~descending =
    if descending then -1 else 1

  let sort_keys =
    [ "CreatedAt"; "UpdatedAt"; "RecencyAt"; "SectionPosition" ]

  (* build_thread_resume_initial_turns_page defaults: no
     cursor, sort Desc, items view Summary.  The plain turns
     list response carries items_revision None. *)
  let resume_initial_defaults =
    [ ("cursor", "None"); ("sort_direction", "Desc");
      ("items_view", "Summary"); ("items_revision", "None") ]

  (* apply_thread_turns_items_view: projection happens only
     when the requested view is not Full AND differs from the
     turn's current view; the view stamp is always overwritten. *)
  let items_view_plan ~requested ~current =
    (requested <> "Full" && requested <> current, requested)

  (* reconstruct: a live running thread OR an in-progress
     active turn counts as live; status normalization runs
     before the active turn merge.  normalize: an Active
     resolved status leaves in-progress turns alone; any
     other status demotes in-progress turns to Interrupted. *)
  let normalize_turn_status ~resolved_active ~turn_status =
    if resolved_active then turn_status
    else if turn_status = "InProgress" then "Interrupted"
    else turn_status

  (* paginate_background_terminals: cursor is an i32 process
     id (parse failure: "invalid cursor: {err}"); the page
     starts at the first terminal whose process id parses and
     exceeds the cursor (unparseable ids are skipped for the
     search but stay in the page); absent limit means all
     remaining, present limit floors at 1; next_cursor is the
     last returned process id only when more remain. *)
  let background_terminal_page ~process_ids ~cursor ~limit =
    let parse_id s = try Some (int_of_string s) with _ -> None in
    match cursor with
    | Some cursor_text when parse_id cursor_text = None ->
        Error ("invalid cursor: " ^ cursor_text)
    | _ ->
        let start =
          match cursor with
          | None -> 0
          | Some cursor_text ->
              let cursor_value =
                match parse_id cursor_text with
                | Some v -> v
                | None -> 0
              in
              let rec find i = function
                | [] -> List.length process_ids
                | id :: rest -> (
                    match parse_id id with
                    | Some v when v > cursor_value -> i
                    | _ -> find (i + 1) rest)
              in
              find 0 process_ids
        in
        let effective_limit =
          match limit with
          | None -> List.length process_ids
          | Some value -> max 1 value
        in
        let rec drop n = function
          | [] -> []
          | _ :: rest when n > 0 -> drop (n - 1) rest
          | xs -> xs
        in
        let rec take n = function
          | [] -> []
          | _ when n <= 0 -> []
          | x :: rest -> x :: take (n - 1) rest
        in
        let page = take effective_limit (drop start process_ids) in
        let next =
          if start + List.length page < List.length process_ids then
            match List.rev page with [] -> None | id :: _ -> Some id
          else None
        in
        Ok (page, next)
end

(* ---------------------------------------------------------------- *)
(* Stored_thread_conversion: stored -> api thread/turn/item shapes.  *)
(* ---------------------------------------------------------------- *)

module Stored_thread_conversion = struct
  (* defer_item_output: only Completed command executions with
     exit_code Some(0) and non-empty aggregated output defer
     (output becomes None), and only when the command_execution
     option is on.  MCP: Completed, result present, error
     absent, no app resource uri/ui, server != "codex_app",
     app context absent or resource-free, option on, and the
     result is deferrable; deferral clears content only. *)
  let defer_command ~status ~exit_code ~output_nonempty ~option_on =
    status = "Completed" && exit_code = Some 0 && output_nonempty
    && option_on

  let defer_mcp ~status ~has_result ~has_error ~server
      ~has_app_resource ~option_on ~deferrable_result =
    status = "Completed" && has_result && not has_error
    && server <> "codex_app" && not has_app_resource && option_on
    && deferrable_result

  (* is_deferrable_mcp_result: structured content or meta
     disqualifies; every content block must be plain output
     text; at least one block must be non-empty.  An empty
     content list is NOT deferrable. *)
  let deferrable_mcp_result ~has_structured ~has_meta ~blocks =
    if has_structured || has_meta then false
    else
      List.for_all (fun block -> block <> None) blocks
      && List.exists
           (fun block -> match block with Some t -> t <> "" | None -> false)
           blocks

  (* stored entries: output_deferred additionally requires
     completed_at_ms present; turn_id is taken (moved) out of
     the stored item before conversion. *)
  let entry_output_deferred ~completed_at_present ~defer_applies =
    completed_at_present && defer_applies

  (* stored_turn_to_api_turn: status maps 1:1; error gains
     misalignment None; items convert in order. *)
  let turn_status_map =
    [ ("Completed", "Completed"); ("Interrupted", "Interrupted");
      ("Failed", "Failed"); ("InProgress", "InProgress") ]

  let turn_fields =
    [ "id"; "client_turn_id"; "root_turn_id"; "items"; "items_view";
      "status"; "error"; "started_at"; "completed_at"; "duration_ms" ]

  (* display_thread_title: stored title is trimmed; empty
     drops; for legacy (non-paginated) threads a title equal
     to the trimmed preview is preview, not a name, and drops;
     paginated threads keep it.  set_thread_name_from_title
     mirrors: empty or preview-equal titles never set name,
     and the stored name is the UNtrimmed title. *)
  let display_title ~paginated ~preview ~stored =
    match stored with
    | None -> None
    | Some title ->
        let title = trim title in
        if title = "" then None
        else if (not paginated) && title = trim preview then None
        else Some title

  let set_name_from_title ~preview ~title =
    if trim title = "" || trim preview = trim title then None
    else Some title

  (* thread_from_stored_thread: session_id = thread id string;
     ephemeral false; status NotLoaded; recency Some; empty
     model_provider falls back; cwd normalization failure
     warns and uses the fallback cwd; git sha/branch/origin
     map from commit_hash/branch/repository_url; section
     appearance icon/color pass through; daybreak program
     propagation is None here (loaded snapshot sets it). *)
  let stored_thread_fields =
    [ "id"; "environments:None"; "extra:None"; "session_id=id";
      "forked_from_id"; "attached_to_thread_id"; "parent_thread_id";
      "preview"; "ephemeral:false"; "section"; "section_entered_at";
      "project_id"; "history_mode"; "model_provider:fallback_if_empty";
      "model"; "reasoning_effort"; "created_at"; "updated_at";
      "recency_at:Some"; "status:NotLoaded"; "path"; "cwd";
      "cli_version"; "originator"; "agent_nickname"; "agent_role";
      "source"; "can_accept_direct_input:None"; "thread_source";
      "git_info"; "name"; "daybreak_enabled";
      "daybreak_program_propagation_enrolled:None"; "turns:[]" ]

  let cwd_normalize_warn err =
    "failed to normalize thread cwd while reading stored thread: "
    ^ err

  (* summary_from_stored_thread: rollout path defaults to
     empty; timestamps keep millisecond RFC3339 precision so
     list cursors round-trip the pagination ordering key;
     provider fallback as above. *)
  let summary_fields =
    [ "conversation_id"; "path:unwrap_or_default"; "preview";
      "timestamp:rfc3339_millis"; "updated_at:rfc3339_millis";
      "model_provider:fallback_if_empty"; "cwd"; "cli_version";
      "source"; "git_info" ]

  (* preview_from_rollout_items: first match wins -- a user
     message response item previews via the legacy user
     message event; a completed function-call-output event
     previews via delivered_prompt_preview; anything else is
     skipped; no match is the empty string. *)
  let preview_sources =
    [ "ResponseItem/UserMessage:user_message_preview";
      "EventMsg/ItemCompleted/FunctionCallOutput:\
       delivered_prompt_preview" ]

  (* build_thread_from_loaded_snapshot: created/updated/recency
     are all the same now; preview empty; forked/attached/
     section/project/git/name/daybreak_enabled None;
     environments Some from snapshot selections; originator
     None when empty; cli_version is the crate version;
     can_accept_direct_input from multi-agent version + source;
     daybreak propagation from the feature flag. *)
  let loaded_snapshot_fields =
    [ "id"; "environments:Some"; "extra:None"; "session_id";
      "forked_from_id:None"; "attached_to_thread_id:None";
      "parent_thread_id"; "preview:empty"; "ephemeral";
      "section:None"; "section_entered_at:None"; "project_id:None";
      "history_mode"; "model_provider"; "model:Some";
      "reasoning_effort"; "created_at:now"; "updated_at:now";
      "recency_at:Some(now)"; "status:NotLoaded"; "path";
      "cwd"; "cli_version:CARGO_PKG_VERSION";
      "originator:none_if_empty"; "agent_nickname"; "agent_role";
      "source"; "can_accept_direct_input:Some"; "thread_source";
      "git_info:None"; "name:None"; "daybreak_enabled:None";
      "daybreak_program_propagation_enrolled:Some(feature)";
      "turns:[]" ]
end

(* ---------------------------------------------------------------- *)
(* Thread_store_errors: every store/core error mapping, verbatim.    *)
(* ---------------------------------------------------------------- *)

module Thread_store_errors = struct
  (* unsupported_thread_store_operation is method-not-found,
     not invalid-request: "{operation} is not supported yet". *)
  let unsupported operation =
    ("method_not_found", operation ^ " is not supported yet")

  let no_rollout thread_id =
    "no rollout found for thread id " ^ thread_id

  (* Each mapper: InvalidRequest passes through, Unsupported
     goes through unsupported(), ThreadNotFound becomes the
     no-rollout invalid-request where listed, the rest is
     internal with a mapper-specific prefix. *)
  let mapper_table =
    [ ("paginated_history_list", "failed to list thread history: ",
       true);
      ("thread_store_list", "failed to list threads: ", false);
      ("thread_store_resume_read", "failed to read thread: ", true) ]

  let map_error ~mapper ~kind ~message ~thread_id =
    match kind with
    | "InvalidRequest" -> ("invalid_request", message)
    | "Unsupported" -> unsupported message
    | "ThreadNotFound" ->
        let has_no_rollout =
          List.exists
            (fun (name, _, flag) -> name = mapper && flag)
            mapper_table
        in
        if has_no_rollout then
          ("invalid_request", no_rollout thread_id)
        else ("internal_error", message)
    | _ ->
        let prefix =
          match
            List.find_opt (fun (name, _, _) -> name = mapper) mapper_table
          with
          | Some (_, prefix, _) -> prefix
          | None -> ""
        in
        ("internal_error", prefix ^ message)

  (* History-load mappers return ThreadReadViewError, converted
     later: InvalidRequest/Unsupported/Internal/JsonRpc arms
     map to invalid_request/unsupported()/internal_error/
     passthrough.  A rollout-path resolution failure means
     "not materialized yet" with entry-point-specific wording;
     thread/read ALSO treats a matching ThreadNotFound that
     way, thread/turns/list does not. *)
  let rollout_path_prefix = "failed to resolve rollout path `"

  let not_materialized ~thread_id ~entry =
    match entry with
    | `Turns_list ->
        "thread " ^ thread_id
        ^ " is not materialized yet; thread/turns/list is \
           unavailable before first user message"
    | `Thread_read ->
        "thread " ^ thread_id
        ^ " is not materialized yet; includeTurns is unavailable \
           before first user message"

  let history_load_error ~entry ~thread_id ~kind ~message
      ~missing_thread_id =
    if kind = "InvalidRequest" && starts_with rollout_path_prefix message
    then ("InvalidRequest", not_materialized ~thread_id ~entry)
    else if
      entry = `Thread_read && kind = "ThreadNotFound"
      && missing_thread_id = thread_id
    then ("InvalidRequest", not_materialized ~thread_id ~entry)
    else if kind = "InvalidRequest" then ("InvalidRequest", message)
    else if kind = "Unsupported" then ("Unsupported", message)
    else
      ( "Internal",
        "failed to load thread history for thread " ^ thread_id
        ^ ": " ^ message )

  (* conversation summary: an InvalidRequest whose message is
     exactly the no-rollout text, or a matching ThreadNotFound,
     becomes "no rollout found for conversation id {id}" --
     note conversation, not thread.  A ThreadNotFound for a
     DIFFERENT id falls to internal. *)
  let summary_not_found conversation_id =
    "no rollout found for conversation id " ^ conversation_id

  let summary_error ~conversation_id ~kind ~message ~missing_thread_id =
    if kind = "InvalidRequest" && message = no_rollout conversation_id
    then ("invalid_request", summary_not_found conversation_id)
    else if kind = "Unsupported" then unsupported message
    else if kind = "ThreadNotFound" && missing_thread_id = conversation_id
    then ("invalid_request", summary_not_found conversation_id)
    else if kind = "InvalidRequest" then ("invalid_request", message)
    else
      ( "internal_error",
        "failed to load conversation summary for " ^ conversation_id
        ^ ": " ^ message )

  let summary_path_error ~path ~kind ~message =
    if kind = "InvalidRequest" then ("invalid_request", message)
    else if kind = "Unsupported" then unsupported message
    else
      ( "internal_error",
        "failed to load conversation summary from " ^ path ^ ": "
        ^ message )

  (* core_thread_write_error: ThreadNotFound -> invalid
     "thread not found: {id}"; InvalidRequest passthrough;
     UnsupportedOperation -> method-not-found passthrough;
     else internal "failed to {operation}: {err}". *)
  let core_write_error ~operation ~kind ~message ~thread_id =
    match kind with
    | "ThreadNotFound" ->
        ("invalid_request", "thread not found: " ^ thread_id)
    | "InvalidRequest" -> ("invalid_request", message)
    | "UnsupportedOperation" -> ("method_not_found", message)
    | _ -> ("internal_error", "failed to " ^ operation ^ ": " ^ message)

  (* thread_store_mutation_error: Conflict joins InvalidRequest
     as invalid-request passthrough (the only mapper where
     Conflict is not internal); internal prefix is
     "failed to {operation} session: {err}" -- note session. *)
  let mutation_error ~operation ~kind ~message =
    match kind with
    | "InvalidRequest" | "Conflict" -> ("invalid_request", message)
    | "Unsupported" -> unsupported message
    | _ ->
        ( "internal_error",
          "failed to " ^ operation ^ " session: " ^ message )
end

(* ---------------------------------------------------------------- *)
(* Message_gates: deserialize + obsolete-field rejection.            *)
(* ---------------------------------------------------------------- *)

module Message_gates = struct
  let connection_rpc_drain_timeout_secs = 30

  (* deserialize_client_request rejects obsolete fields BEFORE
     typed conversion, so a removed field on an otherwise
     malformed request reports the removed field.  Conversion
     failure is invalid-request "Invalid request: {err}". *)
  let deserialize_order =
    [ "reject_obsolete_request_fields"; "ClientRequest::try_from" ]

  let invalid_request_message err = "Invalid request: " ^ err

  (* reject_removed_permission_profile: only thread/start,
     thread/resume, thread/fork, turn/start; only when params
     is an OBJECT containing permissionProfile (a non-object
     params or the key nested deeper passes).  The error is
     invalid-params and names the method. *)
  let permission_profile_methods =
    [ "thread/start"; "thread/resume"; "thread/fork"; "turn/start" ]

  let reject_permission_profile ~method_name ~params_is_object
      ~has_permission_profile =
    if
      List.mem method_name permission_profile_methods
      && params_is_object && has_permission_profile
    then
      Some
        ("`permissionProfile` is no longer supported for `"
        ^ method_name
        ^ "`; use `permissions` with a named profile id instead")
    else None

  (* dispatch_initialized gates, in order: not initialized ->
     experimental reason without experimental api.  Both are
     invalid-request; the experimental message is built from
     the reason by experimental_required_message. *)
  let not_initialized_error = "Not initialized"

  let gate_order =
    [ "initialized"; "experimental_reason"; "track_initialized_request";
      "turn_admission"; "mcp_event_stream_start";
      "search_cancel_target"; "serialization_scope" ]

  (* Turn admission classes: runtime-changing requests admit
     once and are NOT rechecked after serialization queueing
     (already-admitted work finishes during drain); turn-work
     requests admit AND recheck inside the queued future, so
     work still waiting observes a newly closed gate.  Every
     other request takes no admission. *)
  let admission_no_recheck =
    [ "ThreadStart"; "ThreadFork"; "ThreadResume"; "ThreadRevert";
      "ThreadSettingsUpdate"; "ThreadEnvironmentAttach";
      "TurnSettingsUpdate"; "ThreadDelete"; "ThreadArchive" ]

  let admission_recheck =
    [ "ThreadSample"; "ThreadGuardianReview"; "TurnStart";
      "TurnSteer"; "ReviewStart"; "ThreadCompactStart";
      "ThreadShellCommand"; "ThreadQueueStart";
      "ThreadRealtimeStart" ]

  let admission_class arm =
    if List.mem arm admission_no_recheck then `Admit_no_recheck
    else if List.mem arm admission_recheck then `Admit_recheck
    else `No_admission

  (* Search cancel targets are captured at ordered ingress
     (before queueing) so cancellation cannot resolve a reused
     request id later; streaming and final-only searches have
     distinct cancellation scopes. *)
  let search_cancel_scopes =
    [ ("ThreadSearchCancel", "ThreadSearch");
      ("ThreadSearchStreamCancel", "ThreadSearchStream") ]

  (* Queued request body order: hold admission permit, recheck
     if required (error goes to the captured error_request_id
     and the body returns), derive originator from the client
     name (absent -> "none"), run the handler boxed under the
     originator scope, send any handler error.  Serialization
     scope Some enqueues by (connection, scope) key with its
     access mode; None spawns directly. *)
  let queued_body_order =
    [ "hold_turn_admission"; "recheck_admission";
      "originator_from_client_name_or_none";
      "handle_initialized_client_request_boxed";
      "send_error_on_failure" ]

  let originator_fallback = "none"

  (* handle_thread_search: disconnect cancels the search
     token and then still awaits the search future (the
     search itself decides the error); delivery picks the
     response payload variant. *)
  let search_delivery_payload = function
    | "FinalOnly" -> "ThreadSearch"
    | _ -> "ThreadSearchStream"

  (* Initialize reaching handle_initialized is a panic, not an
     error: "Initialize should be handled before initialized
     request dispatch". *)
  let initialize_panic =
    "Initialize should be handled before initialized request dispatch"
end

(* ---------------------------------------------------------------- *)
(* Connection_session: ConnectionSessionState semantics.             *)
(* ---------------------------------------------------------------- *)

module Connection_session = struct
  let session_fields =
    [ "disconnect"; "rpc_gate"; "origin"; "mcp_event_streams";
      "initialized:OnceLock"; "routing" ]

  let initialized_fields =
    [ "policy"; "app_server_client_name"; "client_version";
      "request_attestation"; "client_mcp_extensions" ]

  (* with_auth installs auth into a fresh rpc gate before the
     session exists; new() is with_auth(None).  Every accessor
     defaults when uninitialized: experimental false, opts_out
     false, name/version None, attestation false, extensions
     default.  initialize() is OnceLock set: second call is
     Err(()) and keeps the first session. *)
  let uninitialized_defaults =
    [ ("initialized", "false"); ("experimental_api_enabled", "false");
      ("opts_out", "false"); ("app_server_client_name", "None");
      ("client_version", "None"); ("request_attestation", "false");
      ("client_mcp_extensions", "default") ]

  let initialize_twice = `Second_set_errors_keeps_first

  (* activate(): None when uninitialized; otherwise publishes
     the policy into routing and returns the activation.
     Setup commits the session before enqueueing the reply;
     the router stays on defaults until that attempt returns,
     and only a successful initialize starts registration. *)
  let activate_plan ~initialized ~publish_ok =
    if not initialized then `No_activation
    else if not publish_ok then `No_activation
    else `Activation

  (* MessageProcessor fields: one processor per domain plus
     turn_admission, user_verification, outgoing, startup
     warnings, models/skills/turn-cost workers, and the
     request serialization queues. *)
  let processor_fields =
    [ "turn_admission"; "user_verification"; "outgoing";
      "startup_warnings"; "models_refresh_worker"; "turn_cost_worker";
      "skills_watcher"; "account_processor"; "apps_processor";
      "catalog_processor"; "command_exec_processor";
      "process_exec_processor"; "config_processor";
      "environment_processor"; "external_agent_config_processor";
      "feedback_processor"; "fs_processor"; "git_processor";
      "initialize_processor"; "marketplace_processor";
      "mcp_processor"; "plugin_processor"; "project_processor";
      "remote_control_processor"; "search_processor";
      "thread_goal_processor"; "thread_queue_processor";
      "thread_processor"; "turn_processor";
      "windows_sandbox_processor"; "request_serialization_queues" ]

  let args_fields =
    [ "cloud_skill_provider"; "outgoing"; "analytics_events_client";
      "arg0_paths"; "config"; "startup_cwd"; "config_manager";
      "environment_manager"; "feedback"; "log_db"; "state_db";
      "config_warnings"; "startup_warnings_tx"; "session_source";
      "auth_manager"; "runtime_auth_slot"; "user_verification";
      "installation_id"; "code_mode_session_provider";
      "rpc_transport"; "remote_control_handle";
      "plugin_startup_tasks" ]

  (* plugin_startup_tasks None skips startup tasks; Some keeps
     the initial config-loading path.  startup_cwd is retained
     even when startup falls back to defaults. *)
  let startup_tasks_gate = function
    | None -> `Skip_startup_tasks
    | Some _ -> `Initial_config_loading_path
end

(* ---------------------------------------------------------------- *)
(* Message_lifecycle: process/close/initialize ordering plans.       *)
(* ---------------------------------------------------------------- *)

module Message_lifecycle = struct
  (* process_request: trace log, build ConnectionRequestId,
     request span, W3c trace from request.trace, RequestContext,
     then run_request_with_context registers the context with
     outgoing BEFORE the handler future, instrumented by the
     context span.  The typed path bypasses deserialization
     but keeps identical semantics, sets the caller
     cancellation token on the context, opens broadcasts and
     runs connection_initialized inside, then sends config
     startup warnings to ALL connections (empty target list)
     only when initialize happened. *)
  let process_request_order =
    [ "trace_log"; "connection_request_id"; "request_span";
      "w3c_trace_context"; "request_context";
      "register_request_context"; "handle_client_request" ]

  let typed_request_differences =
    [ "no_deserialization"; "typed_request_span";
      "parent_trace_none"; "caller_cancellation_token";
      "broadcasts_open_inside"; "connection_initialized_inside";
      "config_warnings_to_all_after_initialize" ]

  (* Client notifications (raw and typed) are only logged at
     info; no handler runs. *)
  let notification_log_prefixes =
    [ "<- notification: "; "<- typed notification: " ]

  (* handle_client_request: Initialize goes to the initialize
     processor and maps to session.activate; any other typed
     request dispatches and maps to None activation; a
     deserialize error short-circuits.  Any Err sends the
     error to the connection request id and yields None. *)
  let handle_client_request_plan = function
    | "Initialize" -> `Initialize_then_activate
    | "DeserializeError" -> `Send_error_no_activation
    | _ -> `Dispatch_no_activation

  (* finish_json_initialize order: config startup warnings to
     the joining client, remote-control status to the joining
     client, catalog connection_initialized (embedded catalog
     would be discarded by a config reload), connection_
     initialized, and only then broadcasts open -- queued
     startup messages precede any broadcast. *)
  let finish_json_initialize_order =
    [ "config_warnings_to_joining"; "remote_control_status_to_joining";
      "catalog_connection_initialized"; "connection_initialized";
      "broadcasts_open" ]

  (* connection_initialized order: outgoing first, workspace
     routing notify, thread processor with attestation
     capability. *)
  let connection_initialized_order =
    [ "outgoing.connection_initialized";
      "account.notify_workspace_routing_to_connection";
      "thread.connection_initialized" ]

  (* connection_closed order: cancel disconnect, stop replays,
     close rpc gate, gateway closed, discard closed
     serialization queues, disconnect user verification, clear
     mcp event streams, drain rpc gate with the 30s timeout
     (warn only on timeout), then outgoing/fs/command-exec/
     process-exec/thread connection_closed in that order. *)
  let connection_closed_order =
    [ "disconnect.cancel"; "outgoing.stop_connection_replays";
      "rpc_gate.close"; "account.gateway_connection_closed";
      "serialization_queues.discard_closed";
      "outgoing.disconnect_user_verification_connection";
      "mcp_event_streams.clear"; "rpc_gate.shutdown_timeout_30s";
      "outgoing.connection_closed"; "fs.connection_closed";
      "command_exec.connection_closed";
      "process_exec.connection_closed"; "thread.connection_closed" ]

  let drain_timeout_warn =
    "timed out waiting for connection RPCs to drain"

  (* restore_daemon_threads: each loaded thread takes a turn
     admission permit first -- failure breaks the whole loop,
     it does not skip; resume excludes turns, carries the
     interrupted turn removed from the snapshot map, and a
     failure warns with the error code and continues. *)
  let restore_plan ~admission_ok =
    if admission_ok then `Resume_excluding_turns else `Break_loop

  let restore_warn = "failed to restore saved daemon thread"

  (* drain_background_tasks: models worker, turn-cost worker
     if present, then thread processor.  clear_runtime_
     references: account external auth, apps, models worker,
     skills watcher -- notably not the thread processor. *)
  let drain_order =
    [ "models_refresh_worker.shutdown";
      "turn_cost_worker.shutdown_if_present";
      "thread_processor.drain_background_tasks" ]

  let clear_runtime_order =
    [ "account.clear_external_auth"; "apps.shutdown";
      "models_refresh_worker.shutdown"; "skills_watcher.shutdown" ]

  (* process_response/process_error forward straight to
     outgoing notify with the connection id; response drops
     every field except id and result. *)
  let response_forwarding =
    [ ("process_response", "outgoing.notify_client_response");
      ("process_error", "outgoing.notify_client_error") ]

  (* FsReadFile payload: stdio defers encoding to the writer
     (FsReadFileBytes); every other origin encodes eagerly
     because remote control serializes for segment sizing and
     transmission. *)
  let fs_read_payload ~origin =
    if origin = "Stdio" then "FsReadFileBytes" else "FsReadFile"

  (* Remote-control enable/disable/pairing-start pass the
     ephemeral flag (absent params = false) and the client
     name; status/clients calls do not take the name. *)
  let remote_control_ephemeral_default = false

  (* User-verification arms run boxed so verification
     temporaries stay out of unrelated RPC stack frames, and
     the response is sent with send_response_as_checked. *)
  let user_verification_operations =
    [ ("UserVerificationStatus", "Status");
      ("UserVerificationEnroll", "Enroll");
      ("UserVerificationDelete", "Delete");
      ("UserVerificationVerify", "Verify(params)") ]
end

(* ---------------------------------------------------------------- *)
(* Dispatch_routing: the 200 initialized-request arms, in order.     *)
(* ---------------------------------------------------------------- *)

module Dispatch_routing = struct
  (* Arm -> first processor call in the arm body, extracted in
     source order; "inline" arms answer in place (diagnostics,
     user verification, search helpers, event-stream control,
     prediction, gcp setup, initialize panic). *)
  let routing_table =
    [
      ("Initialize", "inline");
      ("UserVerificationCancel", "outgoing.cancel_user_verification_request");
      ("UserVerificationStatus", "inline");
      ("UserVerificationEnroll", "inline");
      ("UserVerificationDelete", "inline");
      ("UserVerificationVerify", "inline");
      ("ServerDiagnostics", "inline");
      ("ConfigRead", "config_processor.read");
      ("WindowsSandboxReadiness", "windows_sandbox_processor.windows_sandbox_readiness");
      ("ExternalAgentConfigDetect", "external_agent_config_processor.detect");
      ("ExternalAgentConfigImport", "external_agent_config_processor.import");
      ("ExternalAgentConfigImportHistoryRecord", "external_agent_config_processor.record_import_history");
      ("ExternalAgentConfigImportHistoriesRead", "external_agent_config_processor.read_import_histories");
      ("ConfigValueWrite", "config_processor.value_write");
      ("ConfigBatchWrite", "config_processor.batch_write");
      ("ExperimentalFeatureEnablementSet", "config_processor.set_experimental_feature_enablement");
      ("RemoteControlEnable", "remote_control_processor.enable");
      ("RemoteControlDisable", "remote_control_processor.disable");
      ("RemoteControlStatusRead", "remote_control_processor.status_read");
      ("RemoteControlPairingStart", "remote_control_processor.pairing_start");
      ("RemoteControlPairingStatus", "remote_control_processor.pairing_status");
      ("RemoteControlClientsList", "remote_control_processor.clients_list");
      ("RemoteControlClientsRevoke", "remote_control_processor.clients_revoke");
      ("ConfigRequirementsRead", "config_processor.config_requirements_read");
      ("EnvironmentAdd", "environment_processor.environment_add");
      ("EnvironmentInfo", "environment_processor.environment_info");
      ("EnvironmentStatus", "environment_processor.environment_status");
      ("FsReadFile", "fs_processor.read_file");
      ("FsWriteFile", "fs_processor.write_file");
      ("FsCreateDirectory", "fs_processor.create_directory");
      ("FsCreateUniqueDirectory", "fs_processor.create_unique_directory");
      ("FsGetMetadata", "fs_processor.get_metadata");
      ("FsReadDirectory", "fs_processor.read_directory");
      ("FsRemove", "fs_processor.remove");
      ("FsCopy", "fs_processor.copy");
      ("FsWatch", "fs_processor.watch");
      ("FsUnwatch", "fs_processor.unwatch");
      ("ModelProviderList", "config_processor.model_provider_list");
      ("ModelProviderConfigWrite", "config_processor.model_provider_config_write");
      ("ModelProviderDefaultSet", "config_processor.model_provider_default_set");
      ("ModelProviderCapabilitiesRead", "config_processor.model_provider_capabilities_read");
      ("ThreadStart", "thread_processor.thread_start");
      ("ThreadUnsubscribe", "thread_processor.thread_unsubscribe");
      ("ThreadResume", "thread_processor.thread_resume");
      ("ThreadFork", "thread_processor.thread_fork");
      ("ThreadSample", "thread_processor.thread_sample");
      ("ThreadSampleCancel", "outgoing.cancel_thread_sample_request");
      ("ThreadArchive", "thread_processor.thread_archive");
      ("ThreadDelete", "thread_processor.thread_delete");
      ("ThreadIncrementElicitation", "thread_processor.thread_increment_elicitation");
      ("ThreadDecrementElicitation", "thread_processor.thread_decrement_elicitation");
      ("ThreadSetName", "thread_processor.thread_set_name");
      ("ThreadGoalSet", "thread_goal_processor.thread_goal_set");
      ("ThreadGoalGet", "thread_goal_processor.thread_goal_get");
      ("ThreadGoalClear", "thread_goal_processor.thread_goal_clear");
      ("ThreadQueueAdd", "thread_queue_processor.add");
      ("ThreadQueueList", "thread_queue_processor.list");
      ("ThreadQueueUpdate", "thread_queue_processor.update");
      ("ThreadQueueDelete", "thread_queue_processor.delete");
      ("ThreadQueueReorder", "thread_queue_processor.reorder");
      ("ThreadQueueStart", "thread_queue_processor.start");
      ("ThreadMetadataUpdate", "thread_processor.thread_metadata_update");
      ("ThreadAttachmentAdd", "thread_processor.thread_attachment_add");
      ("ThreadAttachmentList", "thread_processor.thread_attachment_list");
      ("ThreadAttachmentOwnerList", "thread_processor.thread_attachment_owner_list");
      ("ThreadAttachmentRemove", "thread_processor.thread_attachment_remove");
      ("ThreadSectionMove", "thread_processor.thread_section_move");
      ("ThreadSectionList", "thread_processor.thread_section_list");
      ("ThreadSectionCreate", "thread_processor.thread_section_create");
      ("ThreadSectionUpdate", "thread_processor.thread_section_update");
      ("ThreadSectionDelete", "thread_processor.thread_section_delete");
      ("ThreadEnvironmentAttach", "turn_processor.thread_environment_attach");
      ("ThreadSettingsUpdate", "turn_processor.thread_settings_update");
      ("ThreadMemoryModeSet", "thread_processor.thread_memory_mode_set");
      ("MemoryStatus", "thread_processor.memory_status");
      ("ThreadMemoryRead", "thread_processor.thread_memory_read");
      ("MemoryReset", "thread_processor.memory_reset");
      ("RolloutCompress", "thread_processor.rollout_compress");
      ("ThreadUnarchive", "thread_processor.thread_unarchive");
      ("ThreadPredictionRequest", "inline");
      ("ThreadCompactStart", "thread_processor.thread_compact_start");
      ("ThreadBackgroundTerminalsClean", "thread_processor.thread_background_terminals_clean");
      ("ThreadBackgroundTerminalsList", "thread_processor.thread_background_terminals_list");
      ("ThreadBackgroundTerminalsTerminate", "thread_processor.thread_background_terminals_terminate");
      ("ThreadRevert", "thread_processor.thread_revert");
      ("ThreadList", "thread_processor.thread_list");
      ("ProjectList", "project_processor.project_list");
      ("ProjectRead", "project_processor.project_read");
      ("ProjectCreate", "project_processor.project_create");
      ("ProjectImport", "project_processor.project_import");
      ("ProjectUpdate", "project_processor.project_update");
      ("ProjectMove", "project_processor.project_move");
      ("ProjectDelete", "project_processor.project_delete");
      ("ThreadSearch", "inline");
      ("ThreadSearchStream", "inline");
      ("ThreadSearchCancel", "inline");
      ("ThreadSearchStreamCancel", "inline");
      ("ThreadSearchOccurrences", "thread_processor.thread_search_occurrences");
      ("ThreadLoadedList", "thread_processor.thread_loaded_list");
      ("ThreadRead", "thread_processor.thread_read");
      ("ThreadReadStateUpdate", "thread_processor.thread_read_state_update");
      ("ThreadTurnsList", "thread_processor.thread_turns_list");
      ("ThreadMetadataList", "thread_processor.thread_metadata_list");
      ("ThreadItemsList", "thread_processor.thread_items_list");
      ("ThreadItemsRead", "thread_processor.thread_items_read");
      ("ThreadImageRead", "thread_processor.thread_image_read");
      ("ThreadShellCommand", "thread_processor.thread_shell_command");
      ("ThreadApproveGuardianDeniedAction", "thread_processor.thread_approve_guardian_denied_action");
      ("GetConversationSummary", "thread_processor.conversation_summary");
      ("SkillsList", "catalog_processor.skills_list");
      ("SkillsExtraRootsSet", "catalog_processor.skills_extra_roots_set");
      ("HooksList", "catalog_processor.hooks_list");
      ("MarketplaceAdd", "marketplace_processor.marketplace_add");
      ("MarketplaceRemove", "marketplace_processor.marketplace_remove");
      ("MarketplaceUpgrade", "marketplace_processor.marketplace_upgrade");
      ("PluginList", "plugin_processor.plugin_list");
      ("PluginSearch", "plugin_processor.plugin_search");
      ("PluginInstalled", "plugin_processor.plugin_installed");
      ("PluginReconcile", "plugin_processor.plugin_reconcile");
      ("PluginRead", "plugin_processor.plugin_read");
      ("PluginSkillRead", "plugin_processor.plugin_skill_read");
      ("PluginShareSave", "plugin_processor.plugin_share_save");
      ("PluginShareUpdateTargets", "plugin_processor.plugin_share_update_targets");
      ("PluginShareList", "plugin_processor.plugin_share_list");
      ("PluginShareCheckout", "plugin_processor.plugin_share_checkout");
      ("PluginShareDelete", "plugin_processor.plugin_share_delete");
      ("AppsRead", "apps_processor.apps_read");
      ("AppsList", "apps_processor.apps_list");
      ("AppsInstalled", "apps_processor.apps_installed");
      ("SkillsConfigWrite", "catalog_processor.skills_config_write");
      ("PluginInstall", "plugin_processor.plugin_install");
      ("PluginUninstall", "plugin_processor.plugin_uninstall");
      ("ModelList", "catalog_processor.model_list");
      ("ExperimentalFeatureList", "catalog_processor.experimental_feature_list");
      ("PermissionProfileList", "catalog_processor.permission_profile_list");
      ("CollaborationModeList", "catalog_processor.collaboration_mode_list");
      ("MockExperimentalMethod", "catalog_processor.mock_experimental_method");
      ("TurnStart", "turn_processor.turn_start");
      ("ThreadGuardianReview", "turn_processor.thread_guardian_review");
      ("ThreadInjectItems", "turn_processor.thread_inject_items");
      ("ThreadPrepareApprovedPlan", "turn_processor.thread_prepare_approved_plan");
      ("TurnSteer", "turn_processor.turn_steer");
      ("TurnSettingsUpdate", "turn_processor.turn_settings_update");
      ("TurnInterrupt", "turn_processor.turn_interrupt");
      ("ThreadRealtimeStart", "turn_processor.thread_realtime_start");
      ("ThreadRealtimeAppendAudio", "turn_processor.thread_realtime_append_audio");
      ("ThreadRealtimeAppendText", "turn_processor.thread_realtime_append_text");
      ("ThreadRealtimeAppendSpeech", "turn_processor.thread_realtime_append_speech");
      ("ThreadRealtimeStop", "turn_processor.thread_realtime_stop");
      ("ThreadTimelineList", "thread_processor.thread_timeline_list");
      ("ThreadRealtimeList", "thread_processor.thread_realtime_list");
      ("ThreadRealtimeListVoices", "turn_processor.thread_realtime_list_voices");
      ("ReviewStart", "turn_processor.review_start");
      ("McpServerOauthLogin", "mcp_processor.mcp_server_oauth_login");
      ("McpServerRefresh", "mcp_processor.mcp_server_refresh");
      ("McpServerStatusList", "mcp_processor.mcp_server_status_list");
      ("McpResourceRead", "mcp_processor.mcp_resource_read");
      ("McpServerEventStreamStart", "inline");
      ("McpServerEventStreamStop", "inline");
      ("McpServerToolCall", "mcp_processor.mcp_server_tool_call");
      ("WindowsSandboxSetupStart", "windows_sandbox_processor.windows_sandbox_setup_start");
      ("LoginAccount", "account_processor.login_account");
      ("BedrockDiscover", "account_processor.bedrock_discover");
      ("BedrockSetup", "account_processor.bedrock_setup");
      ("GcpSetup", "inline");
      ("BedrockCheckGovCloudRequirements", "account_processor.bedrock_check_gov_cloud_requirements");
      ("GatewayOAuthRead", "account_processor.gateway_oauth_read");
      ("GatewayOAuthLogin", "account_processor.gateway_oauth_login");
      ("GatewayOAuthCancel", "account_processor.gateway_oauth_cancel");
      ("AccountSessionsAdd", "account_processor.add_account_session");
      ("AccountSessionsList", "account_processor.list_account_sessions");
      ("AccountSessionsSwitch", "account_processor.switch_account_session");
      ("LogoutAccount", "account_processor.logout_account");
      ("CancelLoginAccount", "account_processor.cancel_login_account");
      ("GetAccount", "account_processor.get_account");
      ("GetAuthStatus", "account_processor.get_auth_status");
      ("GetAccountSecuritySetup", "account_processor.get_account_security_setup");
      ("GetAccountRateLimits", "account_processor.get_account_rate_limits");
      ("ConsumeAccountRateLimitResetCredit", "account_processor.consume_account_rate_limit_reset_credit");
      ("GetAccountTokenUsage", "account_processor.get_account_token_usage");
      ("AccountVoiceSettingsRead", "account_processor.read_voice_settings");
      ("AccountVoiceSettingsWrite", "account_processor.write_voice_settings");
      ("GetWorkspaceMessages", "account_processor.get_workspace_messages");
      ("DismissOrganizationMessage", "account_processor.dismiss_organization_message");
      ("SendAddCreditsNudgeEmail", "account_processor.send_add_credits_nudge_email");
      ("GitDiffToRemote", "git_processor.git_diff_to_remote");
      ("FuzzyFileSearch", "search_processor.fuzzy_file_search");
      ("FuzzyFileSearchSessionStart", "search_processor.fuzzy_file_search_session_start_response");
      ("FuzzyFileSearchSessionUpdate", "search_processor.fuzzy_file_search_session_update_response");
      ("FuzzyFileSearchSessionStop", "search_processor.fuzzy_file_search_session_stop");
      ("OneOffCommandExec", "command_exec_processor.one_off_command_exec");
      ("CommandExecWrite", "command_exec_processor.command_exec_write");
      ("CommandExecResize", "command_exec_processor.command_exec_resize");
      ("CommandExecTerminate", "command_exec_processor.command_exec_terminate");
      ("ProcessSpawn", "process_exec_processor.process_spawn");
      ("ProcessWriteStdin", "process_exec_processor.process_write_stdin");
      ("ProcessKill", "process_exec_processor.process_kill");
      ("ProcessResizePty", "process_exec_processor.process_resize_pty");
      ("FeedbackUpload", "feedback_processor.feedback_upload");
      ("FeedbackSave", "feedback_processor.feedback_save");
    ]

  let arm_count = List.length routing_table

  let route_of arm = List.assoc_opt arm routing_table

  let inline_arms =
    List.filter_map
      (fun (arm, target) -> if target = "inline" then Some arm else None)
      routing_table

  (* Response convention: most arms map to Some(payload);
     fire-and-forget arms (external-agent import, user
     verification via checked send, search cancel helpers)
     answer None because the reply is sent elsewhere or the
     payload is the empty response object. *)
  let response_conventions =
    [ "Some(payload.into())"; "Some(response)"; "None:reply_sent_elsewhere";
      "checked_send:user_verification" ]
end

(* ---------------------------------------------------------------- *)
(* Thread_processor_tests: upstream test bodies, assertion registry. *)
(* ---------------------------------------------------------------- *)

module Thread_processor_tests = struct
  (* thread_processor_tests.rs (1,823 lines, 44 tests): bodies
     are registered by name and subject; they are not run
     (transcription only, differential deferred). *)
  let test_names =
    [ "block_connection_registration";
      "thread_cwd_rejects_invalid_utf8";
      "runtime_workspace_roots_reject_home_relative_paths";
      "storage_failure_classification_does_not_change_mutation_error_policy";
      "normalize_thread_list_cwd_filter_preserves_absolute_paths";
      "normalize_thread_list_cwd_filter_resolves_relative_paths_against_server_cwd";
      "paginates_with_process_id_cursor";
      "forked_from_id_from_rollout";
      "full_resume_restores_only_evicted_payloads";
      "validate_dynamic_tools_rejects_unsupported_input_schema";
      "validate_dynamic_tools_accepts_sanitizable_input_schema";
      "validate_dynamic_tools_accepts_nullable_field_schema";
      "validate_dynamic_tools_accepts_same_name_in_different_namespaces";
      "validate_dynamic_tools_accepts_responses_compatible_identifiers";
      "validate_dynamic_tools_rejects_duplicate_name_in_same_namespace";
      "thread_turns_list_merges_in_progress_active_turn_before_agent_status_running";
      "validate_dynamic_tools_rejects_empty_namespace";
      "validate_dynamic_tools_rejects_reserved_namespace";
      "validate_dynamic_tools_rejects_name_not_supported_by_responses";
      "validate_dynamic_tools_rejects_namespace_not_supported_by_responses";
      "validate_dynamic_tools_rejects_name_longer_than_responses_limit";
      "validate_dynamic_tools_rejects_namespace_fields_over_limits";
      "validate_dynamic_tools_rejects_reserved_responses_namespace";
      "stored_thread_conversions_preserve_timestamps_and_agent_metadata";
      "config_load_error_marks_cloud_config_bundle_failures_for_relogin";
      "config_load_error_leaves_non_cloud_config_bundle_failures_unmarked";
      "config_load_error_marks_non_auth_cloud_config_bundle_failures_without_relogin";
      "config_load_error_marks_invalid_cloud_config_bundle_failures_without_relogin";
      "derive_config_from_params_uses_session_thread_config_model_provider";
      "collect_resume_override_mismatches_includes_service_tier";
      "merge_persisted_resume_metadata_prefers_persisted_model_and_reasoning_effort";
      "merge_persisted_resume_metadata_preserves_explicit_overrides";
      "merge_persisted_resume_metadata_preserves_provider_when_model_overridden";
      "merge_persisted_resume_metadata_skips_persisted_values_when_provider_overridden";
      "merge_persisted_resume_metadata_preserves_provider_when_reasoning_effort_overridden";
      "merge_persisted_resume_metadata_skips_missing_values";
      "read_summary_from_rollout_preserves_forked_from_id";
      "aborting_pending_request_clears_pending_state";
      "late_turn_completion_keeps_the_next_command_approval_answerable";
      "removing_thread_state_clears_listener_and_active_turn_history";
      "removing_auto_attached_connection_preserves_listener_for_other_connections";
      "nested_child_inherits_each_open_ancestor_and_preserves_explicit_resume";
      "wait_for_thread_subscriber_unblocks_after_connection_attaches";
      "closed_connection_cannot_be_reintroduced_by_auto_subscribe";
      "first_attestation_capable_connection_for_thread_only_uses_thread_subscribers";
      "preview_from_rollout_items_prefers_plain_user_messages" ]

  let test_count = List.length test_names
  let upstream_lines = 1823
end

module Filename_scan = struct
  let forbidden_fragments =
    [ "round"; "_r"; "tail"; "longtail"; "deep"; "misc"; "extra";
      "part"; "v2" ]

  let filename_ok name =
    not
      (List.exists
         (fun fragment -> contains_sub name fragment)
         forbidden_fragments)
end

module Differential_scan = struct
  let entries =
    [ "thread processor constants|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Thread_processor_surface|state-compare|filter cap deprecation wordings search term cap";
      "pending metadata staging|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Pending_metadata|jsonrpc-bytes|empty patch no reserve unsupported sqlite wording";
      "native runtime roots|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Pending_metadata|jsonrpc-bytes|absolute only first bad root wins";
      "resume mismatch order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Resume_mismatches|state-compare|thirteen checks all collected roots error propagates";
      "resume mismatch sandbox|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Resume_mismatches|state-compare|danger full access also external sandbox label";
      "resume mismatch ignored overrides|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Resume_mismatches|state-compare|permissions config instructions ignored while running";
      "persisted resume merge|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Persisted_resume_merge|state-compare|provider filled before model gate reasoning counts";
      "persisted permission profile|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Persisted_resume_merge|state-compare|sandbox workspace write key blocks unnamed body";
      "dynamic tool identifier|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Dynamic_tool_validation|jsonrpc-bytes|pattern before length chars not bytes escaped";
      "dynamic tool function order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Dynamic_tool_validation|jsonrpc-bytes|duplicate before defer and schema mcp reserved";
      "dynamic tool namespace order|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Dynamic_tool_validation|jsonrpc-bytes|reserved responses list fresh seen per namespace";
      "thread list id parsing|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Thread_list_filters|jsonrpc-bytes|cap before parse kind interpolated";
      "config overrides mapping|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Thread_list_filters|state-compare|permissions to default permissions arg0 sandbox exe";
      "metadata git field normalize|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Thread_list_filters|jsonrpc-bytes|trim empty rejected clear distinct from absent";
      "turns pagination algebra|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Pagination_cursors|state-compare|empty skips cursor parse anchor include flags";
      "backwards cursor sort key|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Pagination_cursors|state-compare|section rank plus minus one timestamp millis offset";
      "items view projection|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Pagination_cursors|state-compare|full never projects stamp always overwritten";
      "turn status normalization|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Pagination_cursors|state-compare|active keeps in progress else interrupted";
      "background terminals paging|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Pagination_cursors|state-compare|i32 cursor unparseable ids skipped in search";
      "defer item output|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Stored_thread_conversion|state-compare|completed exit zero mcp codex app excluded";
      "stored thread conversion|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Stored_thread_conversion|state-compare|session id equals id provider fallback cwd warn";
      "display title rules|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Stored_thread_conversion|state-compare|legacy preview equal drops paginated keeps";
      "preview from rollout|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Stored_thread_conversion|state-compare|first user message or delivered prompt wins";
      "thread store error mappers|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Thread_store_errors|jsonrpc-bytes|unsupported method not found conflict invalid";
      "not materialized wording|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Thread_store_errors|jsonrpc-bytes|turns list vs include turns entry wording";
      "conversation summary errors|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_message_precision Thread_store_errors|jsonrpc-bytes|conversation id wording different id internal";
      "obsolete permission profile|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Message_gates|jsonrpc-bytes|four methods object params only invalid params";
      "deserialize order|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Message_gates|jsonrpc-bytes|obsolete fields before typed conversion";
      "dispatch gates order|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Message_gates|jsonrpc-bytes|not initialized then experimental reason";
      "turn admission classes|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Message_gates|state-compare|nine no recheck nine recheck rest none";
      "connection session defaults|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Connection_session|state-compare|once lock second initialize errors defaults";
      "connection activation|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Connection_session|notification-order|router defaults until reply attempt returns";
      "finish json initialize order|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Message_lifecycle|notification-order|startup queued before broadcasts open";
      "connection closed order|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Message_lifecycle|notification-order|thirty second drain warn only processor order";
      "daemon restore admission|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Message_lifecycle|state-compare|permit failure breaks loop exclude turns";
      "dispatch routing table|app-server/src/message_processor.rs|codex_appserver_thread_message_precision Dispatch_routing|state-compare|two hundred arms source order inline set";
      "thread processor test bodies|app-server/src/request_processors/thread_processor_tests.rs|codex_appserver_thread_message_precision Thread_processor_tests|state-compare|forty four tests registered not run";
      "filename norm scan thread message|occx/lib/appserver|codex_appserver_thread_message_precision Filename_scan|file-compare|standing item zero residue" ]

  let entry_count = List.length entries
  let first_index = 441
  let last_index = first_index + entry_count - 1
  let verdict = "not-run"
end

module Precision = struct
  let constants =
    [ ("thread_list_max_filter_ids", "100");
      ("max_stream_search_term_bytes", "65536");
      ("dynamic_tool_name_max_len", "128");
      ("dynamic_tool_namespace_max_len", "64");
      ("dynamic_tool_namespace_description_max_len", "1024");
      ("thread_turns_default_limit", "25");
      ("thread_turns_max_limit", "100");
      ("thread_items_default_limit", "25");
      ("thread_items_max_limit", "100");
      ("thread_search_occurrences_default_limit", "50");
      ("thread_search_occurrences_max_limit", "250");
      ("connection_rpc_drain_timeout_secs", "30") ]

  let ordering_corners =
    [ "empty metadata patch reserves no thread id";
      "resume mismatch collection never short-circuits except roots";
      "provider merge precedes the model-override gate";
      "dynamic tool duplicate is reported before defer/schema";
      "same dynamic tool name allowed across namespaces only";
      "thread list id cap is checked before parsing any id";
      "empty turns page never parses the cursor";
      "backwards cursor includes its anchor, next cursor excludes";
      "conflict is invalid-request only in the mutation mapper";
      "obsolete field rejection precedes typed deserialization";
      "turn-work admission rechecks after serialization queueing";
      "broadcasts open only after startup messages are queued";
      "daemon restore admission failure breaks, never skips" ]

  let wire_anchors =
    (J.obj [ ("jsonrpc", J.str R.jsonrpc_version) ], R.jsonrpc_version)

  let self_check_values =
    [ Thread_processor_surface.thread_list_max_filter_ids;
      Dynamic_tool_validation.name_max_len;
      Pagination_cursors.turns_max_limit;
      Dispatch_routing.arm_count;
      Thread_processor_tests.test_count;
      Differential_scan.entry_count;
      List.length Message_gates.admission_recheck ]
end
