(* Semantic round 17 (T8 appserver): COVERAGE long tail item by item --
   thread_processor inner bodies, daemon backend machinery,
   remote-control processor + daemon client, cloud backend request
   mapping, schema generation bodies, crate goldens re-measured, and
   the differential-loop scan registry (registration only).  Every
   item is an executable pure fold / decision function / ordered
   plan: nothing spawns a process or thread, opens a socket, dials
   remote-control/cloud, installs a daemon, emits schema to disk, or
   runs a login/dialogue flow (12h hard rule to 2026-12-24 07:36
   CST); live execution and differential execution stay deferred
   past the hard rule.  All 1:1 first, masking later (user rule):
   upstream embedded constants/endpoints/env names in scope are
   copied verbatim into code below; no credential value exists in
   this surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Thread_pagination  app-server/src/request_processors/
                        thread_processor.rs tail (6540..7333) +
                        head constants/stage-pending (83..430)
   - Thread_inner     thread_processor.rs metadata-update /
                        unarchive / revert / reload bodies and
                        resume-override mismatch collection
   - Daemon_backend   app-server-daemon/src/backend/pid.rs,
                        pid_identity.rs, install_lock.rs,
                        manual_update.rs, update_loop.rs,
                        release_pruning.rs, diagnostics.rs,
                        telemetry.rs, backend/stderr_log.rs,
                        background_command.rs
   - Remote_control   app-server/src/request_processors/
                        remote_control_processor.rs (239) +
                        app-server-daemon/src/remote_control_client.rs
   - Cloud_backend    app-server-client/src/cloud_backend/
                        requests.rs, mod.rs, idle/parked/visible/
                        events/preview/realtime/thread_title/
                        auth/model_defaults/account_plugins/
                        cloud_project/realtime_closes
   - Schema_gen       app-server-protocol/src/export.rs (3142)
                        generation + experimental-filter bodies
   - Crate_goldens    per-crate counts measured locally at 52baeae
   - Differential_scan  scan registry mirrored in COVERAGE.md;
                        registration only, no comparison executed
   - Precision        constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_transport websocket shape (ococ lib/websocket.ml ancestry)
   referenced for the daemon remote-control client plan.  ococ has
   no app-server thread processor, daemon pid/install machinery,
   remote-control processor, cloud backend, schema generator or
   insta suite, so those bodies are new writes over the reused
   wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc

(* ---- shared helpers (pure) --------------------------------------- *)

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j >= !i
    && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then true
  else
    let rec go i =
      i + nn <= hn && (String.sub hay i nn = needle || go (i + 1))
    in
    go 0

let clamp lo hi n = max lo (min hi n)
let opt_map f = function None -> None | Some x -> Some (f x)
let is_some = function Some _ -> true | None -> false

let dedupe_preserve xs =
  let rec go seen = function
    | [] -> []
    | x :: rest ->
        if List.mem x seen then go seen rest else x :: go (x :: seen) rest
  in
  go [] xs

(* ---------------------------------------------------------------- *)
(* Thread_pagination: thread_processor.rs tail pure bodies.          *)
(* ---------------------------------------------------------------- *)

module Thread_pagination = struct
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
  let thread_turns_default_limit = 25
  let thread_turns_max_limit = 100
  let thread_items_default_limit = 25
  let thread_items_max_limit = 100
  let thread_search_occurrences_default_limit = 50
  let thread_search_occurrences_max_limit = 250

  (* thread_turns_page_size / paginate_thread_turns page_size:
     limit.unwrap_or(25).clamp(1,100); limit 0 clamps up, never
     errors.  Items/search occurrences share the clamp shape. *)
  let page_size ~default ~max_limit = function
    | None -> default
    | Some n -> clamp 1 max_limit n

  let thread_turns_page_size limit =
    page_size ~default:thread_turns_default_limit
      ~max_limit:thread_turns_max_limit limit

  let thread_items_page_size limit =
    page_size ~default:thread_items_default_limit
      ~max_limit:thread_items_max_limit limit

  let search_occurrences_page_size limit =
    page_size ~default:thread_search_occurrences_default_limit
      ~max_limit:thread_search_occurrences_max_limit limit

  (* parse_thread_list_ids: length check before any id parse;
     kind is "included"/"excluded" so wording is
     "{kind}ThreadIds accepts at most 100 entries" and
     "invalid {kind} thread id: {err}", both invalid_params. *)
  let parse_thread_list_ids ~kind ~parse ids =
    if List.length ids > thread_list_max_filter_ids then
      Error
        (R.invalid_params
           (Printf.sprintf "%sThreadIds accepts at most %d entries" kind
              thread_list_max_filter_ids))
    else
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | id :: rest -> (
            match parse id with
            | Ok parsed -> go (parsed :: acc) rest
            | Error err ->
                Error
                  (R.invalid_params
                     (Printf.sprintf "invalid %s thread id: %s" kind err)))
      in
      go [] ids

  type sort_direction = Asc | Desc
  type sort_key = Created_at | Updated_at | Recency_at | Section_position

  (* thread_backwards_cursor_for_sort_key: section positions use
     rank cursors "{position+-1}|{thread_id}" (checked arithmetic,
     overflow -> None); timestamps offset by one millisecond toward
     the opposite direction so the reverse query includes the page
     anchor (state DB stores unique millisecond timestamps), then
     RFC3339 millis with Z.  [timestamp_ms] stands in for the
     chrono value; formatting is the caller's rfc3339 step. *)
  let backwards_cursor ~sort_key ~direction ~section_position ~thread_id
      ~timestamp_ms =
    match sort_key with
    | Section_position -> (
        match section_position with
        | None -> None
        | Some position ->
            let shifted =
              match direction with
              | Asc -> if position = max_int then None else Some (position + 1)
              | Desc ->
                  if position = min_int then None else Some (position - 1)
            in
            opt_map (fun p -> Printf.sprintf "%d|%s" p thread_id) shifted)
    | Created_at | Updated_at | Recency_at ->
        let shifted =
          match direction with
          | Asc -> timestamp_ms + 1
          | Desc -> timestamp_ms - 1
        in
        Some (Printf.sprintf "rfc3339-millis:%d" shifted)

  (* ThreadTurnsCursor serde shape: {"turnId":..,"includeAnchor":..}
     camelCase, declaration order.  Serialize failure is
     internal_error "failed to serialize cursor: {err}"; parse
     failure is invalid_request "invalid cursor: {cursor}" with the
     raw cursor echoed, serde detail dropped. *)
  let serialize_turns_cursor ~turn_id ~include_anchor =
    J.to_string
      (J.Object
         [ ("turnId", J.String turn_id);
           ("includeAnchor", J.Bool include_anchor) ])

  let parse_turns_cursor cursor =
    match J.parse cursor with
    | Ok json -> (
        match (J.string_field "turnId" json, J.bool_field "includeAnchor" json)
        with
        | Some turn_id, Some include_anchor -> Ok (turn_id, include_anchor)
        | _ -> Error (R.invalid_request ("invalid cursor: " ^ cursor)))
    | Error _ -> Error (R.invalid_request ("invalid cursor: " ^ cursor))

  type 'a turns_page = {
    turns : 'a list;
    next_cursor : string option;
    backwards_cursor : string option;
  }

  (* paginate_thread_turns over turn ids (payload rides along):
     empty input short-circuits before cursor parse, so a garbage
     cursor on an empty thread is Ok with no cursors.  Anchor
     lookup is by position in the original (ascending) order;
     missing anchor -> invalid_request verbatim.  Desc reverses
     first, then retains index <= anchor (include) / < anchor
     (exclude); Asc retains >= / >.  backwards_cursor is always
     the first returned turn with includeAnchor=true (even on the
     first page); next_cursor exists only when more remain and
     carries the last returned turn with includeAnchor=false. *)
  let paginate_thread_turns ~turn_id_of turns cursor limit direction =
    if turns = [] then Ok { turns = []; next_cursor = None; backwards_cursor = None }
    else
      let anchor_result =
        match cursor with
        | None -> Ok None
        | Some c -> (
            match parse_turns_cursor c with
            | Ok parsed -> Ok (Some parsed)
            | Error e -> Error e)
      in
      match anchor_result with
      | Error e -> Error e
      | Ok anchor ->
          let size = thread_turns_page_size limit in
          let indexed = List.mapi (fun i t -> (i, t)) turns in
          let anchor_index =
            match anchor with
            | None -> None
            | Some (anchor_id, _) ->
                let rec find = function
                  | [] -> None
                  | (i, t) :: rest ->
                      if turn_id_of t = anchor_id then Some i else find rest
                in
                find indexed
          in
          if is_some anchor && anchor_index = None then
            Error
              (R.invalid_request
                 "invalid cursor: anchor turn is no longer present")
          else
            let keyed =
              match (direction, anchor, anchor_index) with
              | Asc, Some (_, include_anchor), Some ai ->
                  List.filter
                    (fun (i, _) -> if include_anchor then i >= ai else i > ai)
                    indexed
              | Asc, _, _ -> indexed
              | Desc, Some (_, include_anchor), Some ai ->
                  List.filter
                    (fun (i, _) -> if include_anchor then i <= ai else i < ai)
                    (List.rev indexed)
              | Desc, _, _ -> List.rev indexed
            in
            let more = List.length keyed > size in
            let page = List.filteri (fun i _ -> i < size) keyed in
            let first_id =
              match page with [] -> None | (_, t) :: _ -> Some (turn_id_of t)
            in
            let last_id =
              match List.rev page with
              | [] -> None
              | (_, t) :: _ -> Some (turn_id_of t)
            in
            Ok
              { turns = List.map snd page;
                backwards_cursor =
                  opt_map
                    (fun id ->
                      serialize_turns_cursor ~turn_id:id ~include_anchor:true)
                    first_id;
                next_cursor =
                  (if more then
                     opt_map
                       (fun id ->
                         serialize_turns_cursor ~turn_id:id
                           ~include_anchor:false)
                       last_id
                   else None) }

  (* build_thread_resume_initial_turns_page defaults: cursor None,
     sort Desc, itemsView Summary.  apply_thread_turns_items_view:
     Full never re-projects; otherwise project only when the turn's
     current view differs, then stamp items_view unconditionally. *)
  let resume_initial_defaults = ("desc", "summary")

  let apply_items_view ~requested ~current ~project items =
    let projected =
      if requested = "full" || current = requested then items
      else project items
    in
    (projected, requested)

  (* reconstruct_thread_turns_for_turns_list +
     normalize_thread_turns_status: live in-progress = running
     thread OR active turn InProgress; when resolved thread status
     is not Active, every InProgress turn demotes to Interrupted;
     active turn merges after normalization. *)
  type turn_status = Completed | Interrupted | Failed | In_progress

  let normalize_turn_statuses ~thread_active statuses =
    if thread_active then statuses
    else
      List.map
        (function In_progress -> Interrupted | s -> s)
        statuses

  (* defer_item_output: only completed command executions with
     exit_code Some(0) and non-empty aggregated output (option on),
     and completed MCP calls with result, no error, server !=
     "codex_app", no app resource uri, and a deferrable result
     (no structuredContent/meta, every content block plain text,
     at least one non-empty).  Command clears aggregatedOutput to
     None; MCP clears content but keeps the result object.
     stored_thread_items_to_entries gates deferral on
     completed_at_ms being Some. *)
  type deferrable =
    | Command of { completed : bool; exit_code : int option; output : string option }
    | Mcp of {
        completed : bool;
        server : string;
        has_result : bool;
        has_error : bool;
        app_resource_uri : string option;
        structured : bool;
        meta : bool;
        text_blocks : string option list;
      }
    | Other_item

  let is_deferrable_mcp_result ~structured ~meta ~text_blocks =
    if structured || meta then false
    else
      let rec go has_text = function
        | [] -> has_text
        | None :: _ -> false
        | Some text :: rest -> go (has_text || text <> "") rest
      in
      go false text_blocks

  let defer_item_output ~command_option ~mcp_option item =
    match item with
    | Command { completed = true; exit_code = Some 0; output = Some out }
      when command_option && out <> "" ->
        true
    | Mcp m
      when mcp_option && m.completed && m.has_result && not m.has_error
           && m.server <> "codex_app" && m.app_resource_uri = None
           && is_deferrable_mcp_result ~structured:m.structured ~meta:m.meta
                ~text_blocks:m.text_blocks ->
        true
    | _ -> false

  let entry_output_deferred ~completed_at_ms ~options item =
    is_some completed_at_ms
    && (match options with
        | None -> false
        | Some (command_option, mcp_option) ->
            defer_item_output ~command_option ~mcp_option item)

  (* stored_turn_to_api_turn: status map is identity by name;
     error gains misalignment:None; items_view is the caller's,
     not stored.  unsupported_thread_store_operation is
     method_not_found "{operation} is not supported yet". *)
  let unsupported_operation operation =
    R.method_not_found (operation ^ " is not supported yet")

  type store_error =
    | Invalid_request of string
    | Unsupported of string
    | Thread_not_found of string
    | Conflict of string
    | Other_store of string

  (* Error-map family, each verbatim: list / resume-read /
     paginated-history / mutation / core-write.  Note mutation
     wording "failed to {operation} session: {err}" and Conflict
     collapsing into invalid_request alongside InvalidRequest. *)
  let store_list_error = function
    | Invalid_request m -> R.invalid_request m
    | Unsupported op -> unsupported_operation op
    | Other_store m -> R.internal_error ("failed to list threads: " ^ m)
    | Thread_not_found id ->
        R.internal_error ("failed to list threads: thread not found: " ^ id)
    | Conflict m -> R.internal_error ("failed to list threads: " ^ m)

  let store_resume_read_error = function
    | Invalid_request m -> R.invalid_request m
    | Unsupported op -> unsupported_operation op
    | Thread_not_found id ->
        R.invalid_request ("no rollout found for thread id " ^ id)
    | Other_store m -> R.internal_error ("failed to read thread: " ^ m)
    | Conflict m -> R.internal_error ("failed to read thread: " ^ m)

  let paginated_history_list_error = function
    | Invalid_request m -> R.invalid_request m
    | Unsupported op -> unsupported_operation op
    | Thread_not_found id ->
        R.invalid_request ("no rollout found for thread id " ^ id)
    | Other_store m ->
        R.internal_error ("failed to list thread history: " ^ m)
    | Conflict m -> R.internal_error ("failed to list thread history: " ^ m)

  let store_mutation_error operation = function
    | Invalid_request m | Conflict m -> R.invalid_request m
    | Unsupported op -> unsupported_operation op
    | Other_store m ->
        R.internal_error
          (Printf.sprintf "failed to %s session: %s" operation m)
    | Thread_not_found id ->
        R.internal_error
          (Printf.sprintf "failed to %s session: thread not found: %s"
             operation id)

  (* thread_turns_list / thread_read history-load errors: the
     "failed to resolve rollout path `" prefix (backtick included)
     rewrites to the not-materialized wording; read additionally
     maps ThreadNotFound with matching id; a mismatched id falls
     through to internal. *)
  let not_materialized thread_id suffix =
    Printf.sprintf "thread %s is not materialized yet; %s" thread_id suffix

  let turns_list_history_error thread_id = function
    | Invalid_request m
      when starts_with "failed to resolve rollout path `" m ->
        R.invalid_request
          (not_materialized thread_id
             "thread/turns/list is unavailable before first user message")
    | Invalid_request m -> R.invalid_request m
    | Unsupported op -> unsupported_operation op
    | Other_store m ->
        R.internal_error
          (Printf.sprintf "failed to load thread history for thread %s: %s"
             thread_id m)
    | Thread_not_found id ->
        R.internal_error
          (Printf.sprintf
             "failed to load thread history for thread %s: thread not \
              found: %s"
             thread_id id)
    | Conflict m ->
        R.internal_error
          (Printf.sprintf "failed to load thread history for thread %s: %s"
             thread_id m)

  let read_history_error thread_id = function
    | Invalid_request m
      when starts_with "failed to resolve rollout path `" m ->
        R.invalid_request
          (not_materialized thread_id
             "includeTurns is unavailable before first user message")
    | Thread_not_found id when id = thread_id ->
        R.invalid_request
          (not_materialized thread_id
             "includeTurns is unavailable before first user message")
    | Invalid_request m -> R.invalid_request m
    | Unsupported op -> unsupported_operation op
    | Other_store m ->
        R.internal_error
          (Printf.sprintf "failed to load thread history for thread %s: %s"
             thread_id m)
    | Thread_not_found id ->
        R.internal_error
          (Printf.sprintf
             "failed to load thread history for thread %s: thread not \
              found: %s"
             thread_id id)
    | Conflict m ->
        R.internal_error
          (Printf.sprintf "failed to load thread history for thread %s: %s"
             thread_id m)

  (* conversation_summary errors: exact no-rollout message match
     (not prefix) or matching ThreadNotFound rewrites thread->conversation
     wording; rollout-path variant keeps the path in internal. *)
  let conversation_summary_id_error conversation_id = function
    | Invalid_request m
      when m = "no rollout found for thread id " ^ conversation_id ->
        R.invalid_request
          ("no rollout found for conversation id " ^ conversation_id)
    | Unsupported op -> unsupported_operation op
    | Thread_not_found id when id = conversation_id ->
        R.invalid_request
          ("no rollout found for conversation id " ^ conversation_id)
    | Invalid_request m -> R.invalid_request m
    | Other_store m ->
        R.internal_error
          (Printf.sprintf "failed to load conversation summary for %s: %s"
             conversation_id m)
    | Thread_not_found id ->
        R.internal_error
          (Printf.sprintf
             "failed to load conversation summary for %s: thread not \
              found: %s"
             conversation_id id)
    | Conflict m ->
        R.internal_error
          (Printf.sprintf "failed to load conversation summary for %s: %s"
             conversation_id m)

  (* display_thread_title / set_thread_name_from_title: legacy
     preview is not promoted to a name; paginated mode may show a
     title equal to preview.  Stored title is trimmed for the
     check but returned untrimmed by display (map trim then filter
     returns the trimmed value upstream: stored.map(str::trim)).
     set_thread_name keeps the original title string. *)
  let display_thread_title ~paginated ~preview stored =
    match stored with
    | None -> None
    | Some title ->
        let title = trim title in
        if title <> "" && (paginated || title <> trim preview) then Some title
        else None

  let set_thread_name_from_title ~preview ~title =
    if trim title = "" || trim preview = trim title then None else Some title

  (* thread_from_stored_thread field rules: session_id = thread id,
     ephemeral false, status NotLoaded, turns [], environments/
     extra/can_accept_direct_input/daybreak_program_propagation
     None, empty model_provider falls back, section_entered_at in
     seconds, cwd normalize failure warns and uses fallback cwd.
     summary_from_stored_thread: rollout_path unwrap_or_default,
     timestamps RFC3339 millis (cursor round-trip), same provider
     fallback.  build_thread_from_loaded_snapshot: preview "",
     forked/attached/section/project/git/name None, created=
     updated=recency=now, cli_version = CARGO_PKG_VERSION,
     originator None when empty. *)
  let provider_or_fallback ~fallback provider =
    if provider = "" then fallback else provider

  let originator_of_snapshot originator =
    if originator = "" then None else Some originator

  (* preview_from_rollout_items: first user-message preview or
     delivered-prompt preview from a completed function-call
     output, whichever rollout item comes first; default "". *)
  let preview_from_items items =
    let rec go = function
      | [] -> ""
      | Some preview :: _ -> preview
      | None :: rest -> go rest
    in
    go items

  (* paginate_background_terminals: cursor is an i32 process id,
     parse error invalid_request "invalid cursor: {err}"; start is
     first terminal whose process_id parses and is > cursor
     (unparseable ids are skipped, not errors), else end.  Limit
     defaults to the full list length, max(1) floor, no upper
     clamp; next_cursor is the last returned process_id string
     only when more remain. *)
  let paginate_background_terminals terminals cursor limit =
    let start_result =
      match cursor with
      | None -> Ok 0
      | Some c -> (
          match int_of_string_opt c with
          | None ->
              Error
                (R.invalid_request
                   ("invalid cursor: invalid digit found in string"))
          | Some cursor_id ->
              let rec find i = function
                | [] -> List.length terminals
                | pid :: rest -> (
                    match int_of_string_opt pid with
                    | Some n when n > cursor_id -> i
                    | _ -> find (i + 1) rest)
              in
              Ok (find 0 terminals))
    in
    match start_result with
    | Error e -> Error e
    | Ok start ->
        let effective =
          max 1 (match limit with None -> List.length terminals | Some n -> n)
        in
        let stop = min (List.length terminals) (start + effective) in
        let page =
          List.filteri (fun i _ -> i >= start && i < stop) terminals
        in
        let next_cursor =
          if stop < List.length terminals then
            match List.rev page with last :: _ -> Some last | [] -> None
          else None
        in
        Ok (page, next_cursor)
end

(* ---------------------------------------------------------------- *)
(* Thread_inner: metadata / revert / resume-override bodies.       *)
(* ---------------------------------------------------------------- *)

module Thread_inner = struct
  (* stage_pending_thread_metadata: empty patch reserves nothing
     and returns None without touching the store; otherwise a
     thread id is reserved first, then staged.  Unsupported ->
     method_not_found "{operation} is unavailable without sqlite
     state"; InvalidRequest passes through; other ->
     "failed to stage {operation} metadata: {err}".
     remove_pending_thread_metadata: None is a no-op; failure only
     warns "failed to remove staged thread metadata for {id}". *)
  let stage_pending_plan ~patch_empty ~operation =
    if patch_empty then [ "return None (no reservation)" ]
    else
      [ "reserve_thread_id";
        "thread_store.stage_pending_thread_metadata";
        "map Unsupported -> method_not_found \"" ^ operation
        ^ " is unavailable without sqlite state\"" ]

  (* native_runtime_workspace_roots: each root must already be
     absolute (checked before conversion, first failure wins, in
     list order), then AbsolutePathBuf conversion, then
     resolve_runtime_workspace_roots normalization. *)
  let native_runtime_workspace_roots roots =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | root :: rest ->
          if not (starts_with "/" root) then
            Error
              (R.invalid_request
                 ("invalid runtimeWorkspaceRoots: path is not absolute: "
                 ^ root))
          else go (root :: acc) rest
    in
    go [] roots

  (* collect_resume_override_mismatches: field order is model,
     model_provider, service_tier, cwd, runtime_workspace_roots,
     approval_policy, approvals_reviewer, sandbox, permissions,
     personality, config, base_instructions, developer_instructions.
     service_tier requested None inside Some means "default";
     sandbox danger-full-access also matches external-sandbox;
     permissions/config/base/developer presence alone mismatches
     (ignored-while-running wording), values never compared.
     runtime roots validation error propagates (not a mismatch). *)
  type resume_request = {
    model : string option;
    model_provider : string option;
    service_tier : string option option;
    cwd : string option;
    runtime_roots : string list option;
    approval_policy : string option;
    approvals_reviewer : string option;
    sandbox : string option;
    permissions_present : bool;
    personality : string option;
    config_present : bool;
    base_instructions_present : bool;
    developer_instructions_present : bool;
  }

  type resume_snapshot = {
    active_model : string;
    active_provider : string;
    active_service_tier : string option;
    selected_service_tier : string option;
    active_cwd : string;
    active_roots : string list;
    active_approval : string;
    active_reviewer : string;
    active_sandbox_label : string;
    active_permission_profile : string;
    active_personality : string option;
  }

  let sandbox_matches requested label =
    match requested with
    | "read-only" -> label = "read-only"
    | "workspace-write" -> label = "workspace-write"
    | "danger-full-access" ->
        label = "danger-full-access" || label = "external-sandbox"
    | _ -> false

  let collect_mismatches req snap =
    let roots_check =
      match req.runtime_roots with
      | None -> Ok None
      | Some roots -> (
          match native_runtime_workspace_roots roots with
          | Ok normalized -> Ok (Some normalized)
          | Error e -> Error e)
    in
    match roots_check with
    | Error e -> Error e
    | Ok normalized_roots ->
        let acc = ref [] in
        let push s = acc := s :: !acc in
        (match req.model with
         | Some m when m <> snap.active_model ->
             push (Printf.sprintf "model requested=%s active=%s" m snap.active_model)
         | _ -> ());
        (match req.model_provider with
         | Some p when p <> snap.active_provider ->
             push
               (Printf.sprintf "model_provider requested=%s active=%s" p
                  snap.active_provider)
         | _ -> ());
        (match req.service_tier with
         | Some tier ->
             let requested =
               Some (match tier with None -> "default" | Some t -> t)
             in
             if requested <> snap.selected_service_tier then
               push
                 (Printf.sprintf "service_tier requested=%s active=%s"
                    (match tier with None -> "None" | Some t -> "Some(" ^ t ^ ")")
                    (match snap.active_service_tier with
                     | None -> "None"
                     | Some t -> "Some(" ^ t ^ ")"))
         | None -> ());
        (match req.cwd with
         | Some cwd when cwd <> snap.active_cwd ->
             push (Printf.sprintf "cwd requested=%s active=%s" cwd snap.active_cwd)
         | _ -> ());
        (match normalized_roots with
         | Some roots when roots <> snap.active_roots ->
             push
               (Printf.sprintf "runtime_workspace_roots requested=[%s] \
                                 active=[%s]"
                  (String.concat "; " roots)
                  (String.concat "; " snap.active_roots))
         | _ -> ());
        (match req.approval_policy with
         | Some a when a <> snap.active_approval ->
             push
               (Printf.sprintf "approval_policy requested=%s active=%s" a
                  snap.active_approval)
         | _ -> ());
        (match req.approvals_reviewer with
         | Some a when a <> snap.active_reviewer ->
             push
               (Printf.sprintf "approvals_reviewer requested=%s active=%s" a
                  snap.active_reviewer)
         | _ -> ());
        (match req.sandbox with
         | Some s when not (sandbox_matches s snap.active_sandbox_label) ->
             push
               (Printf.sprintf "sandbox requested=%s active=%s" s
                  snap.active_sandbox_label)
         | _ -> ());
        if req.permissions_present then
          push
            (Printf.sprintf
               "permissions override was provided and ignored while \
                running; active=%s"
               snap.active_permission_profile);
        (match req.personality with
         | Some p when snap.active_personality <> Some p ->
             push
               (Printf.sprintf "personality requested=%s active=%s" p
                  (match snap.active_personality with
                   | None -> "None"
                   | Some a -> "Some(" ^ a ^ ")"))
         | _ -> ());
        if req.config_present then
          push "config overrides were provided and ignored while running";
        if req.base_instructions_present then
          push
            "baseInstructions override was provided and ignored while running";
        if req.developer_instructions_present then
          push
            "developerInstructions override was provided and ignored while \
             running";
        Ok (List.rev !acc)

  (* merge_persisted_resume_metadata: provider fills from persisted
     unless typesafe or raw "model_provider" override exists --
     even when a model override exists (model/reasoning overrides
     do not imply provider change); then has_model_override stops
     model+effort fill.  Effort lands in raw overrides under
     "model_reasoning_effort" as a string, creating the map.
     has_model_resume_override keys: typesafe model/provider, raw
     model/model_provider/model_reasoning_effort.
     has_permission_override keys: typesafe sandbox_mode/
     permission_profile/default_permissions, raw sandbox_mode/
     default_permissions (raw permission_profile does not count).
     apply_persisted_permission_profile: any permission override
     skips everything; unnamed profile clone additionally skipped
     when a raw sandbox_workspace_write[.x] key exists, but the
     profile id still fills. *)
  let has_model_override ~typesafe_model ~typesafe_provider raw_keys =
    typesafe_model || typesafe_provider
    || List.mem "model" raw_keys
    || List.mem "model_provider" raw_keys
    || List.mem "model_reasoning_effort" raw_keys

  let has_permission_override ~typesafe_sandbox ~typesafe_profile
      ~typesafe_default raw_keys =
    typesafe_sandbox || typesafe_profile || typesafe_default
    || List.mem "sandbox_mode" raw_keys
    || List.mem "default_permissions" raw_keys

  let persisted_profile_fill ~permission_override ~raw_keys =
    if permission_override then (false, false)
    else
      let sandbox_write_key =
        List.exists
          (fun k ->
            k = "sandbox_workspace_write"
            || starts_with "sandbox_workspace_write." k)
          raw_keys
      in
      (true, not sandbox_write_key)

  (* normalize_thread_list_cwd_filters: One wraps, Many keeps
     order (no dedupe), each absolutized against cwd; error
     invalid_params "invalid thread/list cwd filter `{cwd}`: {err}"
     with the original spelling. *)
  let cwd_filter_error cwd err =
    R.invalid_params
      (Printf.sprintf "invalid thread/list cwd filter `%s`: %s" cwd err)

  (* thread_metadata_update guard order: thread id parse
     ("invalid thread id: {err}") -> non-empty project existence
     read (Unsupported passes as method_not_found, other internal
     "failed to read project: {err}", missing invalid_request
     "project not found: {id}") -> at-least-one-field -> gitInfo
     at-least-one-field -> originUrl normalize+sanitize
     ("gitInfo.originUrl must be a valid Git remote") -> sha ->
     branch normalize.  Empty project_id clears (Some None).
     Notification thread/project/updated only when project_update
     present and differs from previous; previous read only when
     updating project, include_archived true, ThreadNotFound ->
     "thread not found: {thread_id}" (raw string id).
     normalize git field: trim, empty-after-trim errors
     "{name} must not be empty", Some None clears, None untouched. *)
  let normalize_git_field name = function
    | None -> Ok None
    | Some None -> Ok (Some None)
    | Some (Some value) ->
        let value = trim value in
        if value = "" then
          Error (R.invalid_request (name ^ " must not be empty"))
        else Ok (Some (Some value))

  let metadata_update_guards ~project_id ~git_info_present
      ~daybreak_present =
    if (not git_info_present) && project_id = None && not daybreak_present
    then
      Error
        (R.invalid_request
           "thread metadata update must include at least one field")
    else Ok ()

  let project_update_of = function
    | None -> None
    | Some "" -> Some None
    | Some id -> Some (Some id)

  let project_notification ~previous ~update =
    match update with
    | None -> false
    | Some project_id -> previous <> Some project_id

  (* thread_unarchive: id parse wording is "invalid session id"
     (not thread id); subtree lookup failure warns and falls back
     to [thread_id]; descendants passed skip(1) (root excluded);
     mutation error operation "unarchive"; live settings overlay
     only when loaded, name attach after status resolve. *)
  let unarchive_plan =
    [ "parse thread id (invalid session id wording)";
      "state_db_spawn_subtree_thread_ids, warn+fallback [root]";
      "unarchive_threads(root, descendants skip 1)";
      "thread_from_stored_thread; live settings if loaded";
      "resolve status (has_in_progress_turn=false); attach name" ]

  (* thread_revert guard/sequence: list-state permit first, load,
     direct-input gate, ephemeral reject, paginated-only reject,
     EMA cancellation snapshot before removal, subscribe before
     shutdown (ConnectionClosed -> internal verbatim), shutdown
     drain must exist, wait shutdown (SubmitFailed/TimedOut
     wordings), 10s drain wait (two distinct timeout/stopped
     wordings), capture config+settings after drain, receipt
     scan Desc page_size 100 NotLoaded (cursor-not-advancing
     bail), remove_thread must return Some, cancel outgoing
     requests keeping subscriptions, store revert, receipt
     retirement only on revert success and never blocks reload,
     reload, then revert_result propagates last -- so a failed
     revert still reloads the thread before erroring. *)
  let revert_shutdown_drain_timeout_secs = 10

  let revert_guard ~ephemeral ~paginated =
    if ephemeral then
      Error
        (R.invalid_request "ephemeral threads do not support thread/revert")
    else if not paginated then
      Error
        (R.invalid_request "thread/revert only supports paginated threads")
    else Ok ()

  let revert_plan =
    [ "acquire thread-list-state permit";
      "load_thread; ensure_direct_input_allowed";
      "ephemeral / paginated guards";
      "snapshot EMA cancellation for replacement";
      "ensure listener (subscribe before shutdown)";
      "wait_for_thread_shutdown; 10s shutdown-drain wait";
      "capture config + restorable settings + client MCP extensions";
      "scan unread receipt suffix (Desc, page 100, NotLoaded)";
      "remove_thread (must exist); cancel outgoing, keep state";
      "store revert_thread; retire receipt if revert ok";
      "reload_paginated_thread; propagate revert_result last" ]

  (* reload_paginated_thread: requested reviewer = saved requested
     or saved reviewer, settings reviewer cleared; collaboration
     model overwrites config model; service tier/personality from
     settings; resumed id must equal original; restore settings,
     checkpoint (replacing resume-time checkpoint), set client
     info, rollout path must exist. *)
  let reload_reviewer ~requested ~reviewer =
    match requested with Some _ -> requested | None -> reviewer
end

(* ---------------------------------------------------------------- *)
(* Daemon_backend: pid / install lock / update machinery bodies.   *)
(* ---------------------------------------------------------------- *)

module Daemon_backend = struct
  let stop_poll_interval_ms = 50
  let stop_force_timeout_secs = 10
  let start_timeout_secs = 10
  let stderr_log_tail_bytes = 4096
  let stderr_diagnostic_bytes = 64 * 1024

  (* PidRecord serde: camelCase pid/processStartTime/
     processIdentity (alias linuxProcessIdentity)/
     executableIdentity; optionals default+skip_serializing_if
     none; legacy timestamp kept for older CLI/updater readers.
     PidFileState: Missing | Starting | Running(record).
     lock_file = pid_file with_extension("pid.lock") -- replaces
     the final extension, does not append. *)
  let pid_record_fields =
    [ "pid"; "processStartTime"; "processIdentity"; "executableIdentity" ]

  let pid_record_aliases = [ ("processIdentity", "linuxProcessIdentity") ]

  let lock_file_of pid_file =
    match String.rindex_opt pid_file '.' with
    | Some i when i > 0 -> String.sub pid_file 0 i ^ ".pid.lock"
    | _ -> pid_file ^ ".pid.lock"

  (* PidLogTail::append_to_context: empty contents appends
     nothing; otherwise header plus each line indented two
     spaces.  running_executable_identity: only an active Running
     record counts; an update-loop record naming our own pid
     re-identifies current_exe (updaters exec a different release
     without changing PID). *)
  let append_log_tail ~context ~path ~contents =
    if contents = "" then context
    else
      let lines = String.split_on_char '\n' contents in
      context ^ "\n\nManaged app-server stderr (" ^ path ^ "):"
      ^ String.concat "" (List.map (fun l -> "\n  " ^ l) lines)

  let identity_source ~command_is_update_loop ~record_pid ~own_pid ~active =
    if not active then "none"
    else if command_is_update_loop && record_pid = own_pid then "current_exe"
    else "record"

  (* install_lock: 30s deadline, 50ms poll.  Unix tool probe via
     /bin/sh: macOS prefers lockf then flock, other unix flock
     only; neither -> directory-lock fallback: publish complete
     metadata (pid + started_at) in a tempdir then symlink
     install.lock.d atomically (older installers delete empty
     lock dirs as stale); stale steal only when owner dead
     (kill(pid,0) ESRCH, or pid unreadable) AND age >= 600s.
     File lock: lockf F_TLOCK or flock LOCK_EX|LOCK_NB on
     install.lock create/truncate(false)/write; WouldBlock (and
     Windows raw 32 / PermissionDenied, share_mode 0) retries,
     other errors context "failed to acquire daemon installer
     lock"; timeout wording carries the lock path.  Drop removes
     the directory symlink only. *)
  let install_lock_deadline_secs = 30
  let install_lock_poll_ms = 50
  let install_lock_stale_grace_secs = 600

  type lock_tool = Lockf | Flock | Directory_fallback

  let lock_tool_of_probe ~is_macos code =
    match code with
    | Some 0 when is_macos -> Ok Lockf
    | Some 1 -> Ok Flock
    | Some 2 -> Ok Directory_fallback
    | _ -> Error "failed to detect daemon installer lock tools"

  let stale_steal ~owner_dead ~age_secs =
    owner_dead && age_secs >= install_lock_stale_grace_secs

  (* manual_update::request: connect manual-update socket; on
     failure take operation lock, re-check connect, then
     unsupported when (not supported) or (no running backend but
     probe succeeds -- a foreign server owns the socket); else
     stop old update loop, spawn one-shot updater from current
     exe with restore_release unless stable standalone, wait 30s
     polling 50ms.  Request bytes "update\n", response capped
     16KiB, JSON Result<UpdateOutput,String>.  Empty response
     (unless PermissionDenied transport error) enters replacement
     wait: 30s deadline, successor connect polling; at
     deadline-29s, if no updater starting/running, restart the
     whole request.  Unsupported outcome from a scheduled/older
     updater while supported here: replace it under operation
     lock unless stable standalone, then re-request.
     handle_request: 7-byte read with 5s timeout, exact
     CHECK_REQUEST "check?\n" -> Check, "update\n" -> update,
     anything else/short/timeout -> Unchanged; Windows peer must
     be non-elevated. *)
  let manual_max_response_bytes = 16 * 1024
  let manual_request_bytes = "update\n"
  let check_request_bytes = "check?\n"
  let manual_wait_deadline_secs = 30
  let manual_poll_ms = 50
  let manual_handle_read_timeout_secs = 5

  let unsupported_message =
    "This command requires a daemon package selected from its managed \
     releases directory."

  type manual_disposition = Check | Update | Unchanged

  let manual_disposition_of_bytes = function
    | "check?\n" -> Check
    | "update\n" -> Update
    | _ -> Unchanged

  (* supported = stable standalone OR managed release (selected
     release parent is canonical releases dir, managed bin is a
     file whose canonical path starts with the release).
     unsupported output still reports managed version (ok()) and
     probed running version (ok()), never errors on either. *)
  let manual_supported ~stable_standalone ~managed_release =
    stable_standalone || managed_release

  (* update_loop constants + gates: initial delay 5min, restart
     retry 50ms, installer stderr tail 2KiB drained within 1s,
     installer URLs per OS copied verbatim (copy-first rule). *)
  let initial_update_delay_secs = 5 * 60
  let restart_retry_interval_ms = 50
  let installer_stderr_tail_bytes = 2 * 1024
  let installer_stderr_drain_timeout_secs = 1
  let install_url_unix = "https://chatgpt.com/codex/install.sh"
  let install_url_windows = "https://chatgpt.com/codex/install.ps1"

  (* stderr_log worker: previous cap 256KiB, current 1MiB, queue
     64 records, record cap 16KiB; prune/preserve-tail keep the
     tail, not the head. *)
  let max_previous_log_bytes = 256 * 1024
  let max_current_log_bytes = 1024 * 1024
  let queued_records = 64
  let max_record_bytes = 16 * 1024

  let preserve_tail ~cap contents =
    let n = String.length contents in
    if n <= cap then contents else String.sub contents (n - cap) cap

  (* diagnostics: event(name, details) and result(stage, started,
     result) pass the result through unchanged, emitting a
     Record{Payload::Event|Outcome} either way -- instrumentation
     never alters the error.  telemetry child_failure classifies
     stderr into a static tag; HANDOFF_ENV and the windows detach
     tag copied verbatim; settings_tags is a fixed 4-tag array. *)
  let telemetry_handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"
  let windows_detach_restricted = "windows_detach_restricted"
  let settings_tag_count = 4

  (* background_command::set_working_directory: daemon children
     run with cwd = state_dir so relative paths and core dumps
     land in daemon state, not the caller's cwd. *)
  let child_cwd = "state_dir"

  (* release_pruning: selection identity recorded before prune;
     prune keeps current + previous selection, owned-mount check
     prevents deleting across mount boundaries. *)
  let pruning_keeps = [ "current selection"; "previous selection" ]
end

(* ---------------------------------------------------------------- *)
(* Remote_control: processor + daemon client bodies.               *)
(* ---------------------------------------------------------------- *)

module Remote_control = struct
  (* Processor handle gate, evaluated before every operation
     (including status_read): no handle -> internal_error
     "remote control is unavailable for this app-server";
     ensure_remote_control_allowed failure -> invalid_request
     with the error's Display.  pairing_status validates params
     BEFORE the handle gate, so a both/neither params error wins
     over unavailability. *)
  let unavailable_message = "remote control is unavailable for this app-server"

  let validate_pairing_status ~pairing_code ~manual_pairing_code =
    match (pairing_code, manual_pairing_code) with
    | Some _, None | None, Some _ -> Ok ()
    | Some _, Some _ ->
        Error
          (R.invalid_request
             "remoteControl/pairing/status accepts either pairingCode or \
              manualPairingCode, not both")
    | None, None ->
        Error
          (R.invalid_request
             "remoteControl/pairing/status requires pairingCode or \
              manualPairingCode")

  (* enable/disable: ephemeral skips both the client-name path
     (enable_ephemeral/disable_ephemeral) and daemon-preference
     persistence; non-ephemeral persists AFTER the handle update
     succeeds, so a persist failure errors a completed enable.
     enable ephemeral errors map via map_enable_error
     (Unavailable/DisabledByRequirements -> invalid_request,
     AuthenticationChanged -> internal_error); non-ephemeral
     enable/disable and persist errors map via map_update_error
     (NotFound/PermissionDenied -> invalid_request, else
     internal).  disable_ephemeral is infallible. *)
  type io_kind =
    | Not_found
    | Permission_denied
    | Invalid_input
    | Would_block
    | Other_io

  let map_update_error kind message =
    match kind with
    | Not_found | Permission_denied -> R.invalid_request message
    | _ -> R.internal_error message

  let map_pairing_error kind message =
    match kind with
    | Invalid_input -> R.invalid_request message
    | _ -> R.internal_error message

  let map_client_management_error kind message =
    match kind with
    | Invalid_input | Not_found | Permission_denied | Would_block ->
        R.invalid_request message
    | _ -> R.internal_error message

  type enable_error = Unavailable | Disabled_by_requirements | Auth_changed

  let map_enable_error kind message =
    match kind with
    | Unavailable | Disabled_by_requirements -> R.invalid_request message
    | Auth_changed -> R.internal_error message

  (* persist_daemon_preference: no settings file -> Ok no-op.
     spawn_blocking: create parent dirs, open daemon.lock beside
     the settings file (create, no truncate, read+write),
     try_lock only -- WouldBlock returns Ok silently (a
     concurrent lifecycle operation wins; the daemon may be
     waiting on this RPC during shutdown), other lock errors
     propagate.  Settings JSON: NotFound -> empty map, parse
     errors propagate; insert remoteControlEnabled bool,
     write_atomically pretty JSON.  Join error -> io::Error::other. *)
  let persist_plan ~has_settings_file ~lock_would_block =
    if not has_settings_file then [ "return Ok (no daemon settings file)" ]
    else if lock_would_block then
      [ "try_lock WouldBlock: return Ok, preference not persisted" ]
    else
      [ "create parent dirs"; "open daemon.lock; try_lock";
        "read settings (NotFound -> {})";
        "insert remoteControlEnabled; write_atomically pretty" ]

  let daemon_lock_name = "daemon.lock"
  let preference_key = "remoteControlEnabled"

  (* Daemon client (remote_control_client.rs): request id is the
     fixed Integer(2) for every remote-control request (initialize
     presumably consumed id 1 in client::initialize); ready
     timeout 10s, pairing timeout 35s (daemon pairing itself is
     30s), invalid-params code -32602 drives legacy fallback. *)
  let ready_timeout_secs = 10
  let pairing_timeout_secs = 35
  let request_id = R.Integer_id 2L
  let invalid_params_code = -32602

  (* initialize_client: client::initialize(experimental_api=true)
     then an "initialized" notification with params None; send
     failure context "failed to send initialized notification".
     enable/disable send ephemeral:true params; pairing sends
     manualCode:true.  All close the websocket (errors ignored)
     after success. *)
  let initialize_plan =
    [ "client::initialize(experimental_api=true)";
      "send initialized notification (params None)" ]

  (* Legacy fallback: send with params; on -32602 for our id,
     resend same method/id with params None; a second -32602 ->
     "{method} rejected legacy params".  Pairing has no fallback:
     -32602 -> "remoteControl/pairing/start rejected manual
     pairing parameters".  Read loop: matching-id response parses
     (context "failed to parse {method} response"), matching-id
     other error -> "{method} failed: {message}",
     remoteControl/status/changed notifications are skipped,
     everything else ignored; per-message timeout context
     "timed out waiting for {method} response" (pairing read has
     no per-message timeout, only the outer 35s). *)
  type rpc_reply = Success | Invalid_params | Failed of string | Skip

  let classify_reply ~id_matches ~is_status_notification ~error_code
      ~error_message method_ =
    if id_matches then
      match error_code with
      | None -> Success
      | Some code when code = invalid_params_code -> Invalid_params
      | Some _ -> Failed (method_ ^ " failed: " ^ error_message)
    else if is_status_notification then Skip
    else Skip

  let legacy_fallback_plan method_ =
    [ "send " ^ method_ ^ " id=2 with ephemeral params";
      "on -32602 resend id=2 params None";
      "second -32602 -> \"" ^ method_ ^ " rejected legacy params\"" ]

  (* wait_for_remote_control_status: only entered when enable
     response status is Connecting; deadline ready_timeout from
     entry; each status/changed notification replaces latest
     (timed_out reset false by From); first non-Connecting
     returns; read error propagates; timeout returns latest with
     timed_out=true (not an error).  ReadyStatus From impls drop
     installation_id, keep status/serverName/environmentId. *)
  type ready_status = {
    status : string;
    server_name : string option;
    environment_id : string option;
    timed_out : bool;
  }

  let wait_status ~initial ~notifications =
    if initial.status <> "connecting" then initial
    else
      let rec go latest = function
        | [] -> { latest with timed_out = true }
        | next :: rest ->
            let latest = { next with timed_out = false } in
            if latest.status <> "connecting" then latest else go latest rest
      in
      go initial notifications

  (* connect_with_retry: retry any connect error until deadline,
     sleeping the caller delay between tries (no backoff growth);
     final error context "app server did not become ready on
     {socket_path}".  enable_with_connect_retry then runs the
     same 10s ready wait. *)
  let connect_retry_plan =
    [ "connect; on error sleep retry_delay while before deadline";
      "final error context: app server did not become ready on {path}" ]
end

(* ---------------------------------------------------------------- *)
(* Cloud_backend: cloud_backend request-mapping bodies.            *)
(* ---------------------------------------------------------------- *)

module Cloud_backend = struct
  let origin = "https://codex-cloud-backend.chatgpt.com"
  let reopen_cloud_thread = "Cloud stream ended. Reopen the conversation to reconnect."
  let recovery_failed =
    "Cloud could not restore the reply stream for this conversation."

  let prepared_event_limit = 8

  (* UnsupportedOperation Display: "{0} is not supported by the
     cloud backend yet." -- the catch-all for unhandled
     ClientRequest variants, keyed by method_name. *)
  let unsupported_operation method_ =
    method_ ^ " is not supported by the cloud backend yet."

  (* list_turns: itemsView must be exactly NotLoaded (None also
     bails) before any client call; sort defaults Desc;
     itemsRevision always None in the response. *)
  let list_turns_guard items_view =
    if items_view = Some "notLoaded" then Ok ()
    else Error "Read cloud turn items separately with thread/items/list."

  (* read_thread: includeTurns bails first; parked thread wins
     over loaded; id must match the open conversation; status
     overlay replaces the thread's status field; readState null. *)
  let read_thread_guard ~include_turns ~open_id ~thread_id =
    if include_turns then Error "Use paginated history for cloud conversations."
    else if open_id <> Some thread_id then
      Error "Open this cloud conversation before reading its transcript."
    else Ok ()

  (* thread_list_query filter gate, all checked before building:
     source_kinds must be [], [Cli,VsCode] or [VsCode,Cli]
     (order-insensitive pair only); cwd/search_term/project/
     parent/ancestor/attached filters unsupported; section_id
     requires sort SectionPosition and no included ids;
     model_providers/excluded ids unsupported only when non-empty
     (empty vec passes).  Sort: CreatedAt default; section sort
     needs a non-blank section id ("Cloud section ordering
     requires a section ID.", id not trimmed before use);
     direction defaults Asc only for section sort, else Desc.
     A sections-not-enabled RPC (code 3, exact message) on a
     section sort rewrites to UnsupportedOperation("Thread
     sections"); other errors propagate. *)
  let source_kinds_ok = function
    | [] | [ "cli"; "vsCode" ] | [ "vsCode"; "cli" ] -> true
    | _ -> false

  type list_filters = {
    source_kinds : string list;
    cwd_present : bool;
    search_term_present : bool;
    section_id_present : bool;
    sort_is_section : bool;
    included_ids_present : bool;
    project_id_present : bool;
    parent_present : bool;
    ancestor_present : bool;
    attached_present : bool;
    model_providers_nonempty : bool;
    excluded_ids_nonempty : bool;
  }

  let list_filters_ok f =
    source_kinds_ok f.source_kinds
    && not f.cwd_present && not f.search_term_present
    && not
         (f.section_id_present
         && ((not f.sort_is_section) || f.included_ids_present))
    && not f.project_id_present && not f.parent_present
    && not f.ancestor_present && not f.attached_present
    && not f.model_providers_nonempty && not f.excluded_ids_nonempty

  let list_query_error = "These cloud conversation filters are not supported yet."

  let sections_not_enabled ~sort_is_section ~code ~message =
    sort_is_section && code = 3 && message = "thread sections are not enabled"

  let default_sort_direction ~sort_is_section = function
    | Some d -> d
    | None -> if sort_is_section then "asc" else "desc"

  (* ThreadStart mapping: model/provider taken out, service_name
     kept only when exactly "codex_cloud" (other values silently
     dropped, not an error), ephemeral Some(false) normalizes to
     None; any remaining non-default params bail verbatim.
     Model defaults load only when both model and provider are
     absent; effort comes with the saved model.  Attach response
     forces paginated history and re-decodes settings, failure
     "The cloud returned unsupported conversation settings." *)
  let start_service_name = function
    | Some "codex_cloud" -> Some "codex_cloud"
    | _ -> None

  let start_bail =
    "Cloud conversations start with server defaults. Custom settings are \
     not supported yet."

  let attach_bail = "The cloud returned unsupported conversation settings."

  (* use_paginated_history: cloud always serves paged history,
     even for legacy-rollout threads; applied to list rows,
     unarchive, attach.  ThreadSetName trims before sending and
     the trimmed params ride the NameSaved receipt;
     thread_name_saved updates the loaded copy only on id match
     but always notifies.  Unarchive notifies after the call,
     before returning the value. *)
  let history_mode_forced = "paginated"

  (* cloud_message preflight order: stable submission id required
     first; turn_trigger "user" keeps model/effort/service_tier
     (default tier value maps to Some(None) clear; fast/priority/
     flex/ultrafast pass; other tiers reject), "exec" keeps
     effort only, anything else keeps none; leftover non-default
     params reject; then input mapping -- consecutive plain text
     parts (both element-free) merge with a single '\n', images
     inline-url/file-id with detail map, local images reject
     with prepare wording, audio/skill/mention reject together.
     Mode is StartIfIdle, shared_access false, skill_files empty
     here (filled by caller). *)
  type tier_decision = Keep_tier of string option option | Reject_tier

  let tier_decision ~default_request_value = function
    | Some (Some tier) when tier = default_request_value ->
        Keep_tier (Some None)
    | Some (Some tier)
      when not (List.mem tier [ "fast"; "priority"; "flex"; "ultrafast" ]) ->
        Reject_tier
    | tier -> Keep_tier tier

  let kept_fields_of_trigger = function
    | Some "user" -> [ "model"; "effort"; "service_tier" ]
    | Some "exec" -> [ "effort" ]
    | _ -> []

  let merge_plain_text parts =
    let rec go acc = function
      | [] -> List.rev acc
      | (text, has_elements) :: rest -> (
          match acc with
          | (prev, false) :: acc_rest when not has_elements ->
              go ((prev ^ "\n" ^ text, false) :: acc_rest) rest
          | _ -> go ((text, has_elements) :: acc) rest)
    in
    go [] parts

  let input_rejections =
    [ ("localImage", "Prepare local images before sending them to Cloud.");
      ("audio|localAudio|skill|mention",
       "Cloud conversations currently accept text and images.") ]

  (* admitted_message/admitted_turn: Started/Steered carry the
     turn, Duplicate carries only turn_id (receipt ok, turn
     request bails), Queued always bails with the reopen wording
     -- cloud accepted without returning a turn is never faked. *)
  let queued_bail =
    "Cloud already accepted this message without returning a turn. Reopen \
     the conversation to see its status before sending again."

  type admission = Started | Steered | Duplicate | Queued

  let admission_receipt_ok = function Queued -> false | _ -> true
  let admission_turn_ok = function Started | Steered -> true | _ -> false

  (* selected_builtin_skills: only a bound composer span counts --
     placeholder "$name", link text "[$label](skill://system/...
     /name)", label = name or "skill-"^name; results are the
     URIs, BTreeSet sorted+deduped.  Bare names/pasted links are
     text. *)
  let builtin_skill_uri ~placeholder ~link_text ~byte_range_text =
    match placeholder with
    | Some ph when starts_with "$" ph -> (
        let name = String.sub ph 1 (String.length ph - 1) in
        let text = byte_range_text in
        ignore link_text;
        if starts_with "[$" text && ends_with ")" text then
          match String.index_opt text ']' with
          | Some close when close + 2 < String.length text ->
              let label = String.sub text 2 (close - 2) in
              let uri =
                String.sub text (close + 2)
                  (String.length text - close - 3)
              in
              let last_segment =
                match String.rindex_opt uri '/' with
                | Some i ->
                    String.sub uri (i + 1) (String.length uri - i - 1)
                | None -> uri
              in
              if
                starts_with "skill://system/" uri && last_segment = name
                && (label = name || label = "skill-" ^ name)
              then Some uri
              else None
          | _ -> None
        else None)
    | _ -> None

  (* Worker/replies (mod.rs): check_reply_stream and
     check_prepared_stream gate attachment health; prepared
     resume buffers at most PREPARED_EVENT_LIMIT=8 events;
     command_thread routes operations by thread id (None for
     global ops); request_result/history_result wrap values,
     history_result visible flag controls error surfacing;
     forward/send_notification drop silently when the output
     channel is closed; cloud_error builds an ErrorNotification
     carrying the thread id.  Idle recovery backoff and parked/
     visible attachment rules were transcribed in round 13;
     realtime request timeout 30s, title stream 30s + 30s idle,
     visible preload 8s, model-default fetch 2s degrading to
     local defaults. *)
  let timeouts =
    [ ("realtime request", 30); ("thread title", 30);
      ("thread title idle", 30); ("visible preload", 8);
      ("model defaults", 2); ("recovery attempt", 8) ]

  (* auth.rs: ORIGIN copied above; validate_cli_config runs the
     round-13 gates before connect; client_requirements strips
     requirements cloud cannot enforce, device requirements are
     derived per device; connect_cli/connect_with_policy never
     fall back to local on auth failure.  cloud_project:
     github origin parsing only, non-GitHub/absent origin -> None
     (no project), never an error.  preview chronological_items
     reverses newest-first pages into display order;
     account_plugins catalog failures degrade, not fatal. *)
  let github_project_of_origin origin =
    if contains_sub origin "github.com" then Some origin else None
end

(* ---------------------------------------------------------------- *)
(* Schema_gen: export.rs generation bodies.                        *)
(* ---------------------------------------------------------------- *)

module Schema_gen = struct
  let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
  let ignored_definitions = [ "Option<()>" ]
  let json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]

  let experimental_dependency_types =
    [ "AwsCredentialType"; "BedrockAwsProfile";
      "BedrockEnvironmentCredential"; "EnvironmentShellInfo";
      "EnvironmentStatusKind"; "FeedbackModelRequestShare";
      "GuardianAssessmentOutcome"; "GuardianRootEvidenceMessage";
      "GuardianRootEvidence"; "RemoteControlClient";
      "RemoteControlClientsListOrder"; "ThreadBackgroundTerminal";
      "ThreadGuardianAssessment"; "ThreadSearchOccurrence";
      "ThreadSearchTextRange"; "TurnSettingsUpdateStatus";
      "UserVerificationBiometricType"; "UserVerificationProof";
      "UserVerificationCancellationReason"; "UserVerificationErrorDetails";
      "UserVerificationFailureReason"; "UserVerificationInvalidRequestReason";
      "UserVerificationRpcError"; "UserVerificationUnavailableReason" ]

  let special_definitions =
    [ "ClientNotification"; "ClientRequest"; "ServerNotification";
      "ServerRequest" ]

  let flat_v2_shared_definitions = [ "ClientRequest"; "ServerNotification" ]

  let v1_client_request_methods =
    [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

  let excluded_server_notification_methods_for_json =
    [ "rawResponseItem/completed"; "rawResponse/completed" ]

  let discriminator_keys =
    [ "type"; "method"; "mode"; "status"; "role"; "reason" ]

  (* GenerateTsOptions default: indices+headers+prettier on,
     experimental off.  generate_ts order: ensure out+v2 dirs;
     export StartupGatewayOAuthChanged, ClientRequest, client
     responses, (experimental only: ThreadItemEntry narrower
     type), ClientNotification, UserVerificationRpcError,
     ModelProviderError, ServerRequest, server responses,
     ServerNotification, ServerNotificationEnvelope; filter
     experimental when off; indices root then v2; headers via
     worker pool min(parallelism, max(1,files)) chunked div_ceil,
     panic -> "TypeScript header worker panicked"; prettier
     --write --log-level warn only when enabled+path given+files
     non-empty, failure wordings verbatim; trim trailing
     whitespace last (after prettier). *)
  let ts_export_order =
    [ "StartupGatewayOAuthChangedNotification"; "ClientRequest";
      "export_client_responses"; "ThreadItemEntry (experimental only)";
      "ClientNotification"; "UserVerificationRpcError";
      "ModelProviderError"; "ServerRequest"; "export_server_responses";
      "ServerNotification"; "ServerNotificationEnvelope";
      "filter_experimental_ts (stable only)"; "generate_index_ts root";
      "generate_index_ts v2"; "prepend headers (worker pool)";
      "prettier --write --log-level warn"; "trim trailing whitespace" ]

  let header_worker_count ~parallelism ~file_count =
    min parallelism (max 1 file_count)

  let header_chunk_size ~file_count ~workers =
    (file_count + workers - 1) / max 1 workers

  (* generate_json order: 11 envelope emitters in fixed order,
     then v2 UserVerificationRpcError/StartupGatewayOAuthChanged/
     ModelProviderError, client params, client responses
     (experimental flag), server params, server responses, client
     notifications, server notifications; retain drops v1-dir
     schemas except the allowlist; bundle; stable filters
     experimental in bundle, writes
     codex_app_server_protocol.schemas.json, flat v2 bundle to
     codex_app_server_protocol.v2.schemas.json, then filters the
     per-file JSON tree.  Internal schema is RolloutLine only. *)
  let json_envelope_order =
    [ "RequestId"; "JSONRPCMessage"; "JSONRPCRequest";
      "JSONRPCNotification"; "JSONRPCResponse"; "JSONRPCError";
      "JSONRPCErrorError"; "ClientRequest"; "ServerRequest";
      "ClientNotification"; "ServerNotification" ]

  let bundle_file = "codex_app_server_protocol.schemas.json"
  let flat_v2_bundle_file = "codex_app_server_protocol.v2.schemas.json"
  let bundle_schema_uri = "http://json-schema.org/draft-07/schema#"
  let bundle_title = "CodexAppServerProtocol"

  (* write_json_schema_with_return: name trimmed; split_namespace
     on first "::"; v1 namespace included only for allowlist;
     ClientRequest strips v1 method variants, ServerNotification
     strips raw-response variants and gains optional emittedAtMs
     (integer/int64, description verbatim, never required);
     DynamicToolCallResponse oneOf becomes exactly-one-required
     of contentItems/structuredContent/errorMessage;
     CodexErrorInfo keep_enum_open_ended (oneOf -> anyOf plus
     {"type":["string","object"]}); numbered-collision detection
     over definitions and $defs; annotate; namespaced names write
     out/{ns}/{logical}.json; ignored definitions not written;
     returned namespace collapses v1/None to None. *)
  let emitted_at_description =
    "Unix timestamp (in milliseconds) when app-server emitted this \
     notification."

  let dynamic_tool_one_of =
    [ "contentItems"; "structuredContent"; "errorMessage" ]

  let split_namespace name =
    let rec find i =
      if i + 1 >= String.length name then None
      else if name.[i] = ':' && name.[i + 1] = ':' then Some i
      else find (i + 1)
    in
    match find 0 with
    | None -> (None, name)
    | Some i ->
        ( Some (String.sub name 0 i),
          String.sub name (i + 2) (String.length name - i - 2) )

  let include_in_json_codegen name =
    let ns, logical = split_namespace (trim name) in
    ns <> Some "v1" || List.mem logical json_v1_allowlist

  let returned_namespace = function
    | Some "v1" | None -> None
    | Some ns -> Some ns

  (* build_schema_bundle: namespaced types collected first
     (first namespace wins per logical/definition name, across
     definitions and $defs); ignored logical names skipped;
     namespaced schemas rewrite refs into their namespace,
     root schemas rewrite to known namespaces; child definitions
     extracted, ignored+special skipped, annotated; a child whose
     target namespace differs from the owner's is not inserted
     (forced ref rewrite on the parent instead, deduped); v1-dir
     children never take a namespace; root object is
     {$schema,title,type:object,definitions} in that insert
     order (write_pretty_json sorts keys anyway). *)
  let bundle_root_keys = [ "$schema"; "title"; "type"; "definitions" ]

  let child_disposition ~owner_ns ~target_ns ~in_v1_dir =
    match target_ns with
    | None -> "insert at root"
    | Some _ when in_v1_dir && owner_ns = None -> "insert at root"
    | Some ns when owner_ns = Some ns -> "insert into namespace " ^ ns
    | Some ns -> "forced ref rewrite to " ^ ns ^ ", do not insert"

  (* build_flat_v2_schema: root/definitions/v2 must be objects
     (verbatim anyhow wordings); flat definitions start as v2
     clone; shared ClientRequest/ServerNotification pulled in
     whole (never filtered by v2-ref presence), their non-v2
     transitive deps collected and inserted unless v2/already
     present; shared definitions extend last (win collisions);
     title gains "V2" suffix; refs #/definitions/v2/ rewritten
     to #/definitions/, then both ensure_no_ref_prefix and
     ensure_referenced_definitions_present must pass. *)
  let flat_v2_errors =
    [ "expected bundle root to be an object";
      "expected bundle definitions map";
      "expected v2 namespace in bundle definitions" ]

  let flat_v2_title title = title ^ "V2"

  (* Experimental filtering, TS: request unions lose arms whose
     method discriminator is experimental (empty method strings
     ignored), type files lose registered experimental fields
     (block comments stripped before property parse; unparseable
     fields kept), experimental method type files removed,
     McpServerElicitationRequestParams user-verification filter;
     unused imports pruned against the filtered body scope.
     JSON: root by title match, definitions recursively through
     namespace maps (a map is a namespace map iff no $-keys, no
     schema keys type/properties/anyOf/oneOf/allOf, all values
     objects), definition match is exact or "::Type" suffix,
     property removal also drops required and recurses into
     "schema"; method variants pruned by const or single-enum
     method; experimental type definitions removed. *)
  let is_namespace_map ~keys ~all_values_objects =
    (not (List.exists (fun k -> starts_with "$" k) keys))
    && (not
          (List.exists
             (fun k ->
               List.mem k [ "type"; "properties"; "anyOf"; "oneOf"; "allOf" ])
             keys))
    && all_values_objects

  let definition_matches_type def_name type_name =
    def_name = type_name || ends_with ("::" ^ type_name) def_name

  let experimental_method_variant ~const_method ~enum_methods methods =
    match const_method with
    | Some m -> List.mem m methods
    | None -> (
        match enum_methods with [ m ] -> List.mem m methods | _ -> false)

  (* Ref rewriting: to-namespace only rewrites #/definitions/
     refs not already prefixed "{ns}/"; to-known-namespaces
     splits name/tail on first '/', namespace lookup falls back
     to the name with trailing ASCII digits trimmed (numbered
     collision variants).  write_pretty_json sorts all objects
     recursively (Cargo/Bazel identical) but keeps array order;
     no trailing newline is added by serde_json::to_vec_pretty. *)
  let rewrite_ref_to_namespace ns reference =
    let prefix = "#/definitions/" in
    if starts_with prefix reference then
      let suffix =
        String.sub reference (String.length prefix)
          (String.length reference - String.length prefix)
      in
      if starts_with (ns ^ "/") suffix then reference
      else prefix ^ ns ^ "/" ^ suffix
    else reference

  let trim_trailing_digits name =
    let i = ref (String.length name) in
    while !i > 0 && name.[!i - 1] >= '0' && name.[!i - 1] <= '9' do
      decr i
    done;
    String.sub name 0 !i

  (* variant_definition_name: method literal wins over type
     literal; PascalCase conversion; Client/ServerRequest ->
     {Pascal}Request, notifications -> {Pascal}Notification,
     EventMsg type -> {Pascal}EventMsg, else {Pascal}{base}.
     Index generation: root index re-exports root ts files plus
     v2 when v2 has any ts; tree variant excludes v2/index.ts
     from the has_v2 check.  ts file listing is sorted;
     recursive listing uses a stack then sorts. *)
  let variant_suffix base ~from_method =
    if from_method then
      match base with
      | "ClientRequest" | "ServerRequest" -> "Request"
      | "ClientNotification" | "ServerNotification" -> "Notification"
      | _ -> base
    else match base with "EventMsg" -> "EventMsg" | _ -> base

  let trim_trailing_line_whitespace content =
    content |> String.split_on_char '\n'
    |> List.map (fun line ->
           let i = ref (String.length line) in
           while !i > 0 && (line.[!i - 1] = ' ' || line.[!i - 1] = '\t') do
             decr i
           done;
           String.sub line 0 !i)
    |> String.concat "\n"
end

(* ---------------------------------------------------------------- *)
(* Crate_goldens: re-measured at 52baeae this round.               *)
(* ---------------------------------------------------------------- *)

module Crate_goldens = struct
  (* (crate, rs files, rs lines, snap files, tokio tests, unit
     tests) measured locally from the upstream tree; counts
     include test files.  Registration only: no suite or golden
     was executed (hard rule). *)
  let crates =
    [ ("app-server", 436, 243372, 5, 1668, 163);
      ("app-server-protocol", 98, 43925, 0, 0, 394);
      ("app-server-transport", 37, 19692, 0, 121, 49);
      ("app-server-daemon", 37, 13379, 0, 80, 25);
      ("app-server-client", 36, 14468, 0, 71, 34);
      ("app-server-remote-client", 6, 1923, 0, 2, 5);
      ("app-server-test-client", 9, 3939, 0, 0, 5);
      ("codex-mcp", 73, 36538, 1, 164, 145);
      ("feedback", 16, 4290, 0, 12, 34) ]

  let totals =
    List.fold_left
      (fun (rs, lines, snap, tokio, unit) (_, r, l, s, t, u) ->
        (rs + r, lines + l, snap + s, tokio + t, unit + u))
      (0, 0, 0, 0, 0) crates

  (* Complete insta snapshot inventory in scope: 5 app-server
     suite snapshots + 1 codex-mcp snapshot. *)
  let snapshots =
    [ "app-server/tests/suite/v2/snapshots/all__suite__v2__guardian_v2__v3_sync__recorded_v3_review_request_history.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_resume__account_tests__thread_resume_account_mismatch.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_resume__model_written_goal_as_untrusted_tool_output.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_sample__sample_compacted_parent_with_pending_tool_call.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_sample__sample_inherits_parent_context.snap";
      "codex-mcp/src/snapshots/codex_mcp__connection_manager__tests__mcp_init_error_display_quotes_server_names.snap" ]

  (* insta compare semantics (registered rounds 11-16, restated
     as the execution contract): header block (source/expression/
     assertion_line) parsed and excluded from body compare,
     redactions applied before compare, INSTA_UPDATE modes
     auto/always/new/no/unseen/force-pass decide write-vs-fail;
     CONTRACT section 7 class decides byte vs semantic compare. *)
  let insta_update_modes =
    [ "auto"; "always"; "new"; "no"; "unseen"; "force-pass" ]
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry only, mirrored in COVERAGE.md.        *)
(* Each entry: name|upstream source|occx module|method|deviation.    *)
(* Methods: jsonrpc-bytes / notification-order / state-compare /     *)
(* file-compare.  No comparison is executed this round.              *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "initialize handshake|app-server/src/request_processors/initialize_processor.rs|codex_server/codex_appserver_live_processors|jsonrpc-bytes|version stamps + userAgent differ by build";
      "unknown method before initialize|app-server/src/message_processor.rs|codex_server/codex_appserver_dispatch_semantics|jsonrpc-bytes|none known";
      "experimental method gate|app-server-protocol/src/experimental_api.rs|codex_appserver_dispatch_semantics/codex_params|jsonrpc-bytes|none known";
      "experimental field gate|app-server-protocol/src/protocol/v2|codex_params/codex_appserver_dispatch_semantics|jsonrpc-bytes|none known";
      "params deserialize errors|app-server-protocol/src/protocol/common.rs|codex_params_table/codex_params|jsonrpc-bytes|serde wording pinned at 52baeae";
      "response encode skip rules|app-server-protocol/src/protocol|codex_responses_table/codex_responses|jsonrpc-bytes|none known";
      "error code table|app-server/src/error_code.rs|codex_rpc/codex_responses|jsonrpc-bytes|no -32700/-32000 on server wire";
      "overload backpressure|app-server-transport/src/transport/mod.rs|codex_transport/codex_appserver_dispatch_semantics|jsonrpc-bytes|timing-dependent, compare codes only";
      "stdio framing + watchdog|app-server-transport/src/transport/stdio.rs|codex_transport/codex_appserver_live_processors|jsonrpc-bytes|45s watchdog not waited out";
      "websocket upgrade + origin|app-server-transport/src/transport/websocket.rs|codex_transport|jsonrpc-bytes|zstd codec pending FFI";
      "unix control socket|app-server-transport/src/transport/unix_socket.rs|codex_transport/codex_appserver_daemon_transport_wiring|state-compare|socket perms 0o600/0o700";
      "thread start/resume/fork|app-server/src/request_processors/thread_processor.rs|codex_thread_store/codex_appserver_thread_lifecycle_daemon_machinery|notification-order|core hook mock vs real model";
      "thread turns pagination|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_cloud Thread_pagination|jsonrpc-bytes|cursor JSON shape pinned";
      "thread items deferral|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_cloud Thread_pagination|jsonrpc-bytes|none known";
      "thread metadata update|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_cloud Thread_inner|notification-order|project notification only on change";
      "thread revert reload|app-server/src/request_processors/thread_processor.rs|codex_appserver_thread_daemon_cloud Thread_inner|notification-order|paginated threads only";
      "turn start/item stream|app-server/src/request_processors/turn_processor.rs|codex_processors/codex_appserver_stdio_turn_mcp_execution|notification-order|model output nondeterministic";
      "turn interrupt/steer|app-server/src/request_processors/turn_processor.rs|codex_processors|notification-order|race window compare terminal state";
      "approval server requests|app-server/src/bespoke_event_handling.rs|codex_appserver_stdio_turn_mcp_execution/codex_appserver_dispatch_semantics|jsonrpc-bytes|server ids from 0";
      "elicitation + user input|app-server/src/bespoke_event_handling.rs|codex_appserver_stdio_turn_mcp_execution|jsonrpc-bytes|none known";
      "command exec sessions|app-server/src/command_exec.rs|codex_appserver_runtime_services Command_live|notification-order|output chunking timing-dependent";
      "fs + process processors|app-server/src/request_processors/fs_processor.rs|codex_processors|jsonrpc-bytes|path normalization host-dependent";
      "config read/write|app-server/src/config_manager_service.rs|codex_appserver_runtime_services Config_live|state-compare|layer stack from config track";
      "mcp stdio connect + tools|codex-mcp/src/rmcp_client.rs|codex_mcp_client/codex_appserver_stdio_turn_mcp_execution|notification-order|server-dependent tool lists";
      "mcp oauth login guards|app-server/src/request_processors/mcp_processor.rs|codex_appserver_live_processors Mcp_connect|jsonrpc-bytes|browser flow deferred";
      "account login arms|app-server/src/request_processors/account_processor.rs|codex_appserver_account_marketplace_processors/codex_appserver_oauth_feedback_remote_semantics|jsonrpc-bytes|token exchange deferred";
      "feedback save archive|feedback/src/lib.rs|codex_feedback_archive|file-compare|zip timestamps/container bytes differ";
      "feedback upload envelope|feedback/src/upload.rs|codex_appserver_oauth_feedback_remote_semantics Feedback|jsonrpc-bytes|network POST deferred";
      "remote control processor|app-server/src/request_processors/remote_control_processor.rs|codex_appserver_thread_daemon_cloud Remote_control|jsonrpc-bytes|enrollment network deferred";
      "daemon remote-control client|app-server-daemon/src/remote_control_client.rs|codex_appserver_thread_daemon_cloud Remote_control|jsonrpc-bytes|legacy -32602 fallback pinned";
      "daemon lifecycle + pid|app-server-daemon/src/backend/pid.rs|codex_appserver_daemon_transport_wiring/codex_appserver_thread_daemon_cloud Daemon_backend|state-compare|pid/start-time host-dependent";
      "daemon install/update|app-server-daemon/src/update_loop.rs|codex_appserver_thread_lifecycle_daemon_machinery/codex_appserver_thread_daemon_cloud|state-compare|installer fetch deferred";
      "cloud request mapping|app-server-client/src/cloud_backend/requests.rs|codex_appserver_thread_daemon_cloud Cloud_backend|jsonrpc-bytes|cloud stream deferred";
      "cloud recovery + parked|app-server-client/src/cloud_backend/idle.rs|codex_appserver_thread_lifecycle_daemon_machinery/codex_appserver_thread_daemon_cloud|notification-order|backoff timing compare bounds";
      "in-process embedder|app-server-client/src/lib.rs|codex_appserver_thread_lifecycle_daemon_machinery In_process|notification-order|guaranteed-delivery set pinned";
      "schema TS generation|app-server-protocol/src/export.rs|codex_appserver_thread_daemon_cloud Schema_gen|file-compare|prettier version affects bytes";
      "schema JSON bundle|app-server-protocol/src/export.rs|codex_appserver_thread_daemon_cloud Schema_gen|file-compare|key sort makes compare canonical";
      "precomputed schema archives|app-server-protocol/src/precomputed_exports.rs|codex_appserver_task_topology_root_driver/codex_appserver_daemon_transport_wiring|file-compare|stable 851ts/335json at 52baeae";
      "crate insta goldens|app-server/tests/suite/v2/snapshots|codex_appserver_thread_daemon_cloud Crate_goldens|file-compare|6 snapshots, header excluded";
      "rollout persistence + resume|app-server/src/thread_history.rs|codex_thread_store/codex_appserver_permissions_history_account_semantics|file-compare|uuidv7/timestamps normalized";
      "sqlite projections|state/src/sqlite.rs|codex_appserver_oauth_feedback_remote_semantics Sqlite|state-compare|OCCX-009 explicit error until wired";
      "test-client harness|app-server-test-client/src/lib.rs|codex_test_client|notification-order|live transports deferred" ]

  let count = List.length entries

  let split_entry entry =
    match String.split_on_char '|' entry with
    | [ name; upstream; occx; meth; deviation ] ->
        Some (name, upstream, occx, meth, deviation)
    | _ -> None

  let methods =
    dedupe_preserve
      (List.filter_map
         (fun e ->
           match split_entry e with
           | Some (_, _, _, meth, _) -> Some meth
           | None -> None)
         entries)
end

(* ---------------------------------------------------------------- *)
(* Precision: constants + ordering corners.                        *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("thread_list_max_filter_ids", "100");
      ("max_stream_search_term_bytes", "65536");
      ("thread_turns_default_limit", "25");
      ("thread_turns_max_limit", "100");
      ("thread_items_max_limit", "100");
      ("search_occurrences_max_limit", "250");
      ("revert_shutdown_drain_timeout_secs", "10");
      ("daemon_stop_poll_ms", "50");
      ("daemon_stop_force_timeout_secs", "10");
      ("daemon_start_timeout_secs", "10");
      ("stderr_log_tail_bytes", "4096");
      ("install_lock_deadline_secs", "30");
      ("install_lock_stale_grace_secs", "600");
      ("manual_max_response_bytes", "16384");
      ("manual_handle_read_timeout_secs", "5");
      ("initial_update_delay_secs", "300");
      ("installer_stderr_tail_bytes", "2048");
      ("remote_ready_timeout_secs", "10");
      ("remote_pairing_timeout_secs", "35");
      ("remote_request_id", "2");
      ("prepared_event_limit", "8");
      ("differential_scan_entries", string_of_int Differential_scan.count) ]

  (* Embedded constants/endpoints/env names copied verbatim into
     code this round (copy-first rule); no credential value
     exists in this surface. *)
  let embedded_constants =
    [ Daemon_backend.install_url_unix;
      Daemon_backend.install_url_windows;
      Daemon_backend.telemetry_handoff_env;
      Cloud_backend.origin;
      Schema_gen.bundle_schema_uri ]

  let ordering_corners =
    [ "empty turns page returns before cursor parse";
      "backwards_cursor present even on first page";
      "pairing_status params validated before handle gate";
      "metadata project existence checked before at-least-one-field";
      "revert reload runs before revert_result propagates";
      "persist daemon preference after handle update succeeds";
      "try_lock WouldBlock silently skips preference persist";
      "cloud list_turns None itemsView bails like non-NotLoaded";
      "cloud service_name other than codex_cloud silently dropped";
      "schema flat-v2 shared definitions extend last and win";
      "write_pretty_json sorts keys, keeps array order, no newline";
      "install-lock stale steal needs dead owner AND age >= 600s";
      "manual empty response enters replacement wait, not error";
      "section backwards cursor rank+-1, timestamp cursor +-1ms" ]

  (* Pure self-check values (not executed this round). *)
  let self_checks =
    [ ("turns page size clamp low", Thread_pagination.thread_turns_page_size (Some 0) = 1);
      ("turns page size clamp high",
       Thread_pagination.thread_turns_page_size (Some 500) = 100);
      ("differential entries parse",
       List.for_all
         (fun e -> Differential_scan.split_entry e <> None)
         Differential_scan.entries);
      ("goldens totals snap", (fun (_, _, s, _, _) -> s) Crate_goldens.totals = 6) ]
end
