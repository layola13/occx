(* Semantic round 18 (T8 appserver): COVERAGE long tail item by item --
   thread_processor inner bodies not yet named in occx, daemon
   machinery (lib/update_loop/managed_install), remote-control runtime
   (mod/websocket/client_tracker), cloud backend (mod/cloud/parked/
   idle), schema generation bodies (export.rs TS scan + JSON bundle
   transforms), crate goldens semantics, precision corners, and the
   differential-loop scan registry extension (registration only).
   Every item is an executable pure fold / decision function / ordered
   plan: nothing spawns a process or thread, opens a socket, dials
   remote-control/cloud, installs a daemon, emits schema to disk, or
   runs a login/dialogue flow (12h hard rule to 2026-12-24 07:36
   CST); live execution and differential execution stay deferred past
   the hard rule.  All 1:1 first, masking later (user rule): upstream
   embedded constants/endpoints/env names in scope are copied verbatim
   into code below; no credential value exists in this surface, so
   none is registered.

   Upstream (openai/codex 52baeae):
   - Thread_body18   app-server/src/request_processors/
                     thread_processor.rs (escape/validate identifier,
                     deprecation notice, item rows, teardown,
                     unsubscribe, archive, elicitation counters,
                     set-name/memory-mode/memory-reset, shell command,
                     guardian approve, loaded list, search rows,
                     read views, list_threads_common, cursor codec,
                     store error maps, conversation-summary errors)
   - Daemon18        app-server-daemon/src/lib.rs, update_loop.rs,
                     managed_install.rs
   - Remote18        app-server-transport/src/transport/
                     remote_control/mod.rs, websocket.rs,
                     client_tracker.rs, enroll.rs, clients.rs,
                     segment.rs, server_api.rs, host_device.rs
   - Cloud18         app-server-client/src/cloud_backend/mod.rs,
                     idle.rs, parked.rs, auth.rs, realtime.rs and
                     app-server-client/src/cloud.rs
   - Schema18        app-server-protocol/src/export.rs (experimental
                     TS filter scan state, JSON definitions/ref
                     transforms, annotate/variant titles, index)
   - Goldens18       per-crate counts measured locally at 52baeae +
                     insta snapshot header/naming semantics
   - Differential_scan18  scan registry extension mirrored in
                     COVERAGE.md; registration only, no comparison
                     executed
   - Precision18     constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_transport websocket shape (ococ lib/websocket.ml ancestry)
   referenced for the remote-control runtime plans.  ococ has no
   app-server thread processor, daemon machinery, remote-control
   runtime, cloud backend, schema generator or insta suite, so those
   bodies are new writes over the reused wire/error shapes. *)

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

let find_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  let rec go i =
    if i + nn > hn then None
    else if String.sub hay i nn = needle then Some i
    else go (i + 1)
  in
  if nn = 0 then Some 0 else go 0

let rfind_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  let rec go i =
    if i < 0 then None
    else if String.sub hay i nn = needle then Some i
    else go (i - 1)
  in
  if nn = 0 then Some hn else go (hn - nn)

let clamp lo hi n = max lo (min hi n)
let is_some = function Some _ -> true | None -> false

let dedupe_preserve xs =
  let rec go seen = function
    | [] -> []
    | x :: rest ->
        if List.mem x seen then go seen rest else x :: go (x :: seen) rest
  in
  go [] xs

let sort_dedupe xs = dedupe_preserve (List.sort String.compare xs)

(* Rust str::chars().count(): UTF-8 scalar count, continuation bytes
   (10xxxxxx) do not start a char. *)
let char_count s =
  let n = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr n)
    s;
  !n

(* Rust char::escape_default per byte/char, as used by
   escape_identifier_for_error (str::escape_default): printable ASCII
   passes, tab/CR/LF and backslash/quote escapes are named, else is
   \u{...} over the scalar.  Byte-wise approximation for non-ASCII:
   each UTF-8 lead byte starts a scalar whose code point is decoded. *)
let escape_default s =
  let buf = Buffer.create (String.length s + 8) in
  let i = ref 0 and n = String.length s in
  while !i < n do
    let c = s.[!i] in
    let code = Char.code c in
    if code < 0x80 then begin
      (match c with
       | '\t' -> Buffer.add_string buf "\\t"
       | '\r' -> Buffer.add_string buf "\\r"
       | '\n' -> Buffer.add_string buf "\\n"
       | '\\' -> Buffer.add_string buf "\\\\"
       | '\'' -> Buffer.add_string buf "\\'"
       | '"' -> Buffer.add_string buf "\\\""
       | c when code >= 0x20 && code < 0x7F -> Buffer.add_char buf c
       | _ -> Buffer.add_string buf (Printf.sprintf "\\u{%x}" code));
      incr i
    end
    else begin
      let len =
        if code land 0xE0 = 0xC0 then 2
        else if code land 0xF0 = 0xE0 then 3
        else if code land 0xF8 = 0xF0 then 4
        else 1
      in
      let cp = ref (code land (0x7F lsr len)) in
      for k = 1 to len - 1 do
        if !i + k < n then
          cp := (!cp lsl 6) lor (Char.code s.[!i + k] land 0x3F)
      done;
      Buffer.add_string buf (Printf.sprintf "\\u{%x}" !cp);
      i := !i + len
    end
  done;
  Buffer.contents buf

let basename path =
  match rfind_sub path "/" with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

let dirname path =
  match rfind_sub path "/" with
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)
  | None -> None

let join_path a b = if a = "" then b else if ends_with "/" a then a ^ b else a ^ "/" ^ b

let file_stem path =
  let base = basename path in
  match rfind_sub base "." with
  | Some 0 -> base
  | Some i -> String.sub base 0 i
  | None -> base

let extension path =
  let base = basename path in
  match rfind_sub base "." with
  | Some i when i > 0 ->
      Some (String.sub base (i + 1) (String.length base - i - 1))
  | _ -> None

let trim_end_digits s =
  let i = ref (String.length s) in
  while !i > 0 && s.[!i - 1] >= '0' && s.[!i - 1] <= '9' do
    decr i
  done;
  String.sub s 0 !i

(* ---------------------------------------------------------------- *)
(* Thread_body18: thread_processor.rs inner bodies.                  *)
(* ---------------------------------------------------------------- *)

module Thread_body18 = struct
  let dynamic_tool_name_max_len = 128
  let dynamic_tool_namespace_max_len = 64
  let dynamic_tool_namespace_description_max_len = 1024
  let dynamic_tool_identifier_pattern = "^[a-zA-Z0-9_-]+$"
  let thread_list_default_limit = 25
  let thread_list_max_limit = 100
  let max_stream_search_term_bytes = 64 * 1024

  let escape_identifier_for_error value = escape_default value

  (* validate_dynamic_tool_identifier: byte-class check runs BEFORE
     the char-length check; empty passes both (all() on empty bytes,
     0 <= max_len) -- emptiness is rejected by callers, not here. *)
  let validate_dynamic_tool_identifier ~value ~label ~max_len :
      (unit, string) result =
    let byte_ok c =
      (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || c = '_' || c = '-'
    in
    let rec all_ok i =
      i >= String.length value || (byte_ok value.[i] && all_ok (i + 1))
    in
    if not (all_ok 0) then
      Error
        (Printf.sprintf
           "%s must match %s to match Responses API: %s" label
           dynamic_tool_identifier_pattern
           (escape_identifier_for_error value))
    else if char_count value > max_len then
      Error
        (Printf.sprintf
           "%s must be at most %d characters to match Responses API: %s"
           label max_len (escape_identifier_for_error value))
    else Ok ()

  (* send_deprecation_notice: targeted at exactly one connection,
     details always None. *)
  let deprecation_notice ~connection_id ~summary =
    ( [ connection_id ],
      J.Object
        [ ("method", J.String "deprecationNotice");
          ( "params",
            J.Object
              [ ("summary", J.String summary); ("details", J.Null) ] )
        ] )

  (* can_defer_images: only Ok(false) (definitely not NFS) defers;
     NFS and unknown filesystem both keep images inline. *)
  type nfs_probe = Nfs_yes | Nfs_no | Nfs_unknown

  let can_defer_images = function Nfs_no -> true | Nfs_yes | Nfs_unknown -> false

  (* thread_item_rows: spawn_blocking projection only when deferring
     AND at least one entry may have a deferrable image; worker join
     failure is internal_error "image reference worker failed". *)
  type item_rows_plan = Rows_original | Rows_project_blocking

  let thread_item_rows_plan ~defer_images ~any_deferrable =
    if defer_images && any_deferrable then Rows_project_blocking
    else Rows_original

  let image_worker_error = R.internal_error "image reference worker failed"

  (* finalize_thread_teardown order: cancel server requests for the
     thread (error None) -> remove watch (while cold resume still
     waits) -> remove thread state (owns the resume lock). *)
  let finalize_thread_teardown_plan =
    [ "outgoing.cancel_requests_for_thread(thread_id, error=None)";
      "thread_watch_manager.remove_thread(thread_id.to_string())";
      "thread_state_manager.remove_thread_state(thread_id)" ]

  (* thread_unsubscribe_response_inner: goal-resume lock held across
     unsubscribe; not-loaded thread finalizes teardown only when no
     subscribers remain, and still answers NotLoaded either way. *)
  type unsubscribe_status = Not_loaded | Unsubscribed | Not_subscribed

  let unsubscribe_status_name = function
    | Not_loaded -> "notLoaded"
    | Unsubscribed -> "unsubscribed"
    | Not_subscribed -> "notSubscribed"

  let thread_unsubscribe_decision ~thread_loaded ~was_subscribed
      ~has_subscribers =
    if not thread_loaded then
      (Not_loaded, if has_subscribers then [] else finalize_thread_teardown_plan)
    else if was_subscribed then (Unsubscribed, [])
    else (Not_subscribed, [])

  let invalid_thread_id_error err =
    R.invalid_request ("invalid thread id: " ^ err)

  (* Archive parses the id with the older "invalid session id"
     wording, unlike unsubscribe/set-name "invalid thread id". *)
  let invalid_session_id_error err =
    R.invalid_request ("invalid session id: " ^ err)

  (* listener_task_context field inventory (Arc clones + codex_home
     path buf); no other processor state is shared with the listener. *)
  let listener_task_context_fields =
    [ "thread_manager"; "thread_store"; "thread_state_manager";
      "outgoing"; "pending_thread_unloads"; "thread_watch_manager";
      "codex_home"; "skills_watcher"; "turn_cost_worker" ]

  (* thread_archive_response: subtree ids first (root at index 0);
     loaded non-ephemeral root is persisted before lookup; root read
     include_archived=false (error fatal), descendants
     include_archived=true (read error only warned + skipped);
     already-archived ids are not re-archived; empty set answers
     success with no notifications; descendants archive in reverse
     order (archive_thread_ids[1..].reverse()) while prepare runs
     root first then descendants reversed; writer locks cover the
     whole subtree, not just the archived subset. *)
  type archive_read = Archived | Not_archived | Read_error of string

  let thread_archive_plan ~root ~descendants =
    (* descendants: (id, archive_read) in subtree order *)
    let root_ids =
      match root with
      | Not_archived -> [ "root" ]
      | Archived -> []
      | Read_error _ -> []
    in
    let desc_ids =
      List.filter_map
        (fun (id, st) -> match st with Not_archived -> Some id | _ -> None)
        descendants
    in
    let archive_ids = root_ids @ List.rev desc_ids in
    let prepare_order =
      "root"
      :: List.rev (List.map fst descendants)
    in
    (archive_ids, if archive_ids = [] then [] else prepare_order)

  let archive_descendant_warn ~descendant_id ~thread_id ~err =
    Printf.sprintf
      "failed to read spawned descendant thread %s while archiving %s: %s"
      descendant_id thread_id err

  (* Elicitation counters: paused = count > 0 in both directions;
     increment failure is always internal, decrement maps
     InvalidRequest details to invalid_request and anything else to
     internal, with distinct verb wording. *)
  let elicitation_response count =
    J.Object [ ("count", J.int count); ("paused", J.Bool (count > 0)) ]

  let increment_elicitation_error err =
    R.internal_error
      ("failed to increment out-of-band elicitation counter: " ^ err)

  type decrement_error_kind = Dec_invalid_request of string | Dec_other of string

  let decrement_elicitation_error = function
    | Dec_invalid_request message -> R.invalid_request message
    | Dec_other err ->
        R.internal_error
          ("failed to decrement out-of-band elicitation counter: " ^ err)

  (* thread_set_name_response_inner: normalize (trim, empty -> None)
     before the thread-list-state permit; patch is name=Some(Some
     name), include_archived=false; notification carries Some name. *)
  let normalize_thread_name name =
    let trimmed = trim name in
    if trimmed = "" then None else Some trimmed

  let thread_set_name_plan ~name =
    match normalize_thread_name name with
    | None -> Error (R.invalid_request "thread name must not be empty")
    | Some name ->
        Ok
          ( [ "acquire_thread_list_state_permit";
              "update_thread_metadata(name=Some(Some(name)), \
               include_archived=false)";
              "notify thread/name/updated {threadName: Some(name)}" ],
            name )

  (* thread_memory_mode_set_response_inner: no permit, patch
     memory_mode=Some(mode.to_core()), include_archived=false. *)
  let thread_memory_mode_set_plan mode =
    [ "update_thread_metadata(memory_mode=Some(" ^ mode
      ^ ".to_core()), include_archived=false)" ]

  let core_thread_write_error ~action ~err =
    (* core_thread_write_error(action, err) wording family *)
    Printf.sprintf "failed to %s: %s" action err

  (* memory_reset_response_inner order: sqlite rows first (absent db
     is internal "sqlite state db unavailable for memory reset"),
     then memory root directory contents under codex_home. *)
  let memory_reset_plan ~state_db_available ~codex_home =
    if not state_db_available then
      Error
        (R.internal_error "sqlite state db unavailable for memory reset")
    else
      Ok
        [ "state_db.clear_all_memory_data()";
          "clear_memory_roots_contents(" ^ codex_home ^ ")" ]

  let memory_reset_rows_error err =
    R.internal_error ("failed to clear memory rows in memories db: " ^ err)

  let memory_reset_dirs_error ~codex_home ~err =
    R.internal_error
      (Printf.sprintf "failed to clear memory directories under %s: %s"
         codex_home err)

  (* normalize_thread_metadata_git_field: double-option preserved;
     Some(Some v) trims and rejects empty-after-trim. *)
  let normalize_thread_metadata_git_field value name :
      (string option option, R.error) result =
    match value with
    | Some (Some v) ->
        let v = trim v in
        if v = "" then
          Error (R.invalid_request (name ^ " must not be empty"))
        else Ok (Some (Some v))
    | Some None -> Ok (Some None)
    | None -> Ok None

  (* thread_shell_command_inner guard order: trim+empty command ->
     timeoutMs non-negative (invalid_params, not invalid_request) ->
     load_thread -> direct-input gate -> local environment present
     (internal) -> Op::RunUserShellCommand submission. *)
  let thread_shell_command_plan ~command ~timeout_ms ~local_env :
      (string list, R.error) result =
    let command = trim command in
    if command = "" then
      Error (R.invalid_request "command must not be empty")
    else
      match timeout_ms with
      | Some t when t < 0 ->
          Error
            (R.invalid_params
               (Printf.sprintf
                  "thread/shellCommand timeoutMs must be non-negative, \
                   got %d"
                  t))
      | _ ->
          if not local_env then
            Error (R.internal_error "local environment is not configured")
          else
            Ok
              [ "load_thread(thread_id)";
                "ensure_direct_input_allowed(thread)";
                "submit Op::RunUserShellCommand { command, timeout_ms }"
              ]

  let shell_command_submit_error err =
    R.internal_error ("failed to start shell command: " ^ err)

  (* thread_approve_guardian_denied_action_inner: event JSON decode
     precedes load_thread; direct-input gate precedes submission. *)
  let approve_guardian_plan ~event_decodes =
    if not event_decodes then
      Error
        (R.invalid_request "invalid Guardian denial event: <serde error>")
    else
      Ok
        [ "load_thread(thread_id)";
          "ensure_direct_input_allowed(thread)";
          "submit Op::ApproveGuardianDeniedAction { event }" ]

  let approve_guardian_submit_error err =
    R.internal_error ("failed to approve Guardian denial: " ^ err)

  (* thread_loaded_list_response_inner: sample threads excluded;
     empty data short-circuits before cursor validation; ids sorted
     as strings; cursor is a thread id, binary-search start is
     idx+1 on hit and insertion point on miss; limit defaults to
     total, floored at 1; next_cursor only when end < total. *)
  let thread_loaded_list_page ~ids ~cursor ~limit :
      (string list * string option, R.error) result =
    let data = List.sort String.compare ids in
    let total = List.length data in
    if total = 0 then Ok ([], None)
    else
      let start_result =
        match cursor with
        | None -> Ok 0
        | Some cursor ->
            (* ThreadId::from_string success is modelled by the caller
               passing a parseable id; unparseable is flagged with a
               leading '!' in this pure fold. *)
            if starts_with "!" cursor then
              Error
                (R.invalid_request
                   ("invalid cursor: "
                   ^ String.sub cursor 1 (String.length cursor - 1)))
            else
              let rec bs lo hi =
                if lo >= hi then lo
                else
                  let mid = (lo + hi) / 2 in
                  let v = List.nth data mid in
                  if v = cursor then mid + 1
                  else if v < cursor then bs (mid + 1) hi
                  else bs lo mid
              in
              Ok (bs 0 total)
      in
      match start_result with
      | Error e -> Error e
      | Ok start ->
          let effective = max 1 (Option.value limit ~default:total) in
          let end_ = min total (start + effective) in
          let page =
            List.filteri (fun i _ -> i >= start && i < end_) data
          in
          let next_cursor =
            if end_ < total then
              match List.rev page with last :: _ -> Some last | [] -> None
            else None
          in
          Ok (page, next_cursor)

  (* Search rows: stored rows convert 1:1 with snippet preserved;
     provisional rows overlay watch-manager statuses only (no full
     enrich); full rows run enrich_loaded_threads. *)
  type search_row_kind = Search_stored | Search_provisional | Search_enriched

  let search_row_plan = function
    | Search_stored -> [ "thread_from_stored_thread each; keep snippet" ]
    | Search_provisional ->
        [ "thread_search_stored_rows";
          "overlay loaded_statuses_for_threads by thread id" ]
    | Search_enriched ->
        [ "thread_search_stored_rows";
          "enrich_loaded_threads(thread_manager, watch_manager)" ]

  (* read_stored_thread_for_read error taxonomy: missing-for-read ->
     None (not an error); InvalidRequest/Unsupported keep their
     class; everything else internal "failed to read thread: {err}".
     include_archived is always true on this path. *)
  type store_error =
    | Store_missing
    | Store_invalid_request of string
    | Store_unsupported of string
    | Store_not_found of string
    | Store_other of string

  type read_view_error =
    | View_none
    | View_invalid_request of string
    | View_unsupported of string
    | View_internal of string
    | View_jsonrpc of R.error

  let read_stored_thread_error = function
    | Store_missing -> View_none
    | Store_invalid_request message -> View_invalid_request message
    | Store_unsupported operation -> View_unsupported operation
    | Store_not_found _ | Store_other _ as e ->
        let msg =
          match e with
          | Store_not_found id -> "thread not found: " ^ id
          | Store_other m -> m
          | _ -> ""
        in
        View_internal ("failed to read thread: " ^ msg)

  (* load_persisted_thread_for_read: include_turns + paginated reads
     metadata first (include_history=false) then full turns from the
     paginated store; legacy include_turns reads history inline and
     builds turns from rollout items; no turns = metadata only. *)
  let load_persisted_plan ~include_turns ~paginated =
    if include_turns && paginated then
      [ "read_stored_thread_for_read(include_history=false)";
        "if paginated: thread_from_stored_thread";
        "thread.turns = paginated_thread_full_turns(thread_id)" ]
    else if include_turns then
      [ "read_stored_thread_for_read(include_history=true)";
        "thread_from_stored_thread";
        "thread.turns = build_legacy_api_turns_from_rollout_items(history)"
      ]
    else
      [ "read_stored_thread_for_read(include_history=false)";
        "thread_from_stored_thread (turns empty)" ]

  (* load_live_thread_view: ephemeral + includeTurns is
     InvalidRequest "ephemeral threads do not support includeTurns";
     persisted overlay fills path from rollout_path when absent,
     session_id from startup metadata, ephemeral + direct-input from
     the live snapshot; without turns the display title is applied
     and it returns before attach_thread_name; with turns paginated
     persists first, legacy loads history include_archived=true. *)
  let load_live_view_plan ~ephemeral ~include_turns ~paginated :
      (string list, read_view_error) result =
    if ephemeral && include_turns then
      Error
        (View_invalid_request
           "ephemeral threads do not support includeTurns")
    else if ephemeral then
      Ok [ "build_thread_from_loaded_snapshot(configured_snapshot)" ]
    else
      Ok
        ([ "load_persisted_thread_for_read(include_turns=false)";
           "overlay path/session_id/ephemeral/can_accept_direct_input";
           "apply_live_thread_settings" ]
        @
        if not include_turns then
          [ "apply display_thread_title to name; return" ]
        else
          [ "attach_thread_name(thread_id, thread)" ]
          @
          if paginated then
            [ "persist_thread(Standard)";
              "thread.turns = paginated_thread_full_turns" ]
          else
            [ "load_history(include_archived=true)";
              "thread.turns = build_legacy_api_turns_from_rollout_items" ])

  (* stored_thread_to_api_thread / attach_thread_name /
     stored_thread_item_to_api_item shapes. *)
  let stored_thread_to_api_plan ~include_turns =
    [ "thread_from_stored_thread(stored, fallback_provider, cwd)" ]
    @
    if include_turns then
      [ "populate_thread_turns_from_history(active_turn=None)" ]
    else []

  let attach_thread_name_plan =
    [ "read_thread(include_archived=true, include_history=false)";
      "if display_thread_title(history_mode, preview, stored.name): \
       thread.name = title" ]

  let stored_thread_item_to_api_item ~payload ~started_at_ms
      ~completed_at_ms =
    J.Object
      [ ("payload", payload);
        ("startedAtMs", J.opt_string (Option.map string_of_int started_at_ms)
         |> fun _ ->
           match started_at_ms with
           | Some n -> J.int n
           | None -> J.Null);
        ( "completedAtMs",
          match completed_at_ms with Some n -> J.int n | None -> J.Null )
      ]

  (* local_history_account: None unless current_account_only AND the
     store is the local store; API-key auth sees all local history
     (None); otherwise user/account ids from cached ChatGPT auth
     (either may be None). *)
  type auth_kind = Auth_none | Auth_api_key | Auth_chatgpt of string option * string option

  let local_history_account ~current_account_only ~is_local_store ~auth =
    if (not current_account_only) || not is_local_store then None
    else
      match auth with
      | Auth_api_key -> None
      | Auth_none -> Some (None, None)
      | Auth_chatgpt (user_id, account_id) -> Some (user_id, account_id)

  (* list_threads_common filter resolution: explicit empty provider
     list means no provider filter; parent-scoped relation with no
     providers also means none; otherwise default to the configured
     provider.  Parent-scoped with no source kinds skips source
     filtering entirely (empty allowed_sources, no post-filter). *)
  let list_provider_filter ~model_providers ~parent_scoped ~config_provider =
    match model_providers with
    | Some [] -> None
    | Some providers -> Some providers
    | None -> if parent_scoped then None else Some [ config_provider ]

  let list_source_filter_plan ~parent_scoped ~source_kinds_given =
    if parent_scoped && not source_kinds_given then
      "allowed_sources=[]; source_kind_filter=None"
    else "compute_source_filters(source_kinds)"

  (* list_threads_common loop: page_size = min(remaining, 100);
     post-filter account/source/cwd/excluded per item, stopping the
     page scan once remaining is filled; a repeated cursor (even on
     a full page) is internal "thread listing returned a repeated
     cursor"; next_cursor is returned even when remaining hits 0. *)
  let list_threads_loop_plan =
    [ "seen_cursors = {initial cursor if any}; remaining = page_size";
      "while remaining > 0: store page of min(remaining, 100)";
      "post-filter account.includes / excluded / source_kind / cwd";
      "break page scan when filtered reaches remaining";
      "repeated next_cursor -> internal_error repeated cursor";
      "remaining = requested - collected; stop at 0 or no cursor" ]

  let repeated_cursor_error =
    R.internal_error "thread listing returned a repeated cursor"

  (* Turns cursor codec: JSON {turnId, includeAnchor}; serialize
     failure internal, parse failure invalid_request with the raw
     cursor echoed. *)
  let serialize_thread_turns_cursor ~turn_id ~include_anchor =
    J.to_string
      (J.Object
         [ ("turnId", J.String turn_id);
           ("includeAnchor", J.Bool include_anchor) ])

  let parse_thread_turns_cursor cursor :
      (string * bool, R.error) result =
    match J.parse cursor with
    | Ok json -> (
        match (J.string_field "turnId" json, J.bool_field "includeAnchor" json)
        with
        | Some turn_id, Some include_anchor -> Ok (turn_id, include_anchor)
        | _ -> Error (R.invalid_request ("invalid cursor: " ^ cursor)))
    | Error _ -> Error (R.invalid_request ("invalid cursor: " ^ cursor))

  let serialize_cursor_error err =
    R.internal_error ("failed to serialize cursor: " ^ err)

  (* Store error maps (list / resume-read / summary). *)
  let unsupported_thread_store_operation operation =
    R.invalid_request ("unsupported thread store operation: " ^ operation)

  let thread_store_list_error = function
    | Store_invalid_request message -> R.invalid_request message
    | Store_unsupported operation ->
        unsupported_thread_store_operation operation
    | Store_missing | Store_not_found _ | Store_other _ as e ->
        let msg =
          match e with
          | Store_other m -> m
          | Store_not_found id -> "thread not found: " ^ id
          | _ -> "missing"
        in
        R.internal_error ("failed to list threads: " ^ msg)

  let thread_store_resume_read_error = function
    | Store_invalid_request message -> R.invalid_request message
    | Store_unsupported operation ->
        unsupported_thread_store_operation operation
    | Store_not_found thread_id ->
        R.invalid_request ("no rollout found for thread id " ^ thread_id)
    | Store_missing | Store_other _ as e ->
        let msg = match e with Store_other m -> m | _ -> "missing" in
        R.internal_error ("failed to read thread: " ^ msg)

  let conversation_summary_not_found_error conversation_id =
    R.invalid_request
      ("no rollout found for conversation id " ^ conversation_id)

  (* Summary by id: an InvalidRequest whose message is exactly the
     no-rollout-for-thread wording, or ThreadNotFound for the same
     id, collapses to the conversation-id not-found wording; other
     InvalidRequest passes through; Unsupported keeps its class. *)
  let conversation_summary_thread_id_read_error ~conversation_id err =
    let no_rollout = "no rollout found for thread id " ^ conversation_id in
    match err with
    | Store_invalid_request message when message = no_rollout ->
        conversation_summary_not_found_error conversation_id
    | Store_unsupported operation ->
        unsupported_thread_store_operation operation
    | Store_not_found thread_id when thread_id = conversation_id ->
        conversation_summary_not_found_error conversation_id
    | Store_invalid_request message -> R.invalid_request message
    | Store_missing | Store_not_found _ | Store_other _ as e ->
        let msg =
          match e with
          | Store_other m -> m
          | Store_not_found id -> "thread not found: " ^ id
          | _ -> "missing"
        in
        R.internal_error
          (Printf.sprintf "failed to load conversation summary for %s: %s"
             conversation_id msg)

  let conversation_summary_rollout_path_read_error ~path err =
    match err with
    | Store_invalid_request message -> R.invalid_request message
    | Store_unsupported operation ->
        unsupported_thread_store_operation operation
    | Store_missing | Store_not_found _ | Store_other _ as e ->
        let msg =
          match e with
          | Store_other m -> m
          | Store_not_found id -> "thread not found: " ^ id
          | _ -> "missing"
        in
        R.internal_error
          (Printf.sprintf "failed to load conversation summary from %s: %s"
             path msg)
end

(* ---------------------------------------------------------------- *)
(* Daemon18: app-server-daemon lib.rs / update_loop.rs /             *)
(* managed_install.rs bodies.                                        *)
(* ---------------------------------------------------------------- *)

module Daemon18 = struct
  let start_poll_interval_ms = 50
  (* START_TIMEOUT: 30s on macOS/Linux, 10s elsewhere. *)
  let start_timeout_secs ~macos_or_linux = if macos_or_linux then 30 else 10

  (* OPERATION_LOCK_TIMEOUT = MAX_SHUTDOWN_GRACE_SECONDS (300) + 75. *)
  let max_shutdown_grace_seconds = 5 * 60
  let operation_lock_timeout_secs = max_shutdown_grace_seconds + 75
  let legacy_pid_file_name = "app-server.pid"
  let legacy_update_pid_file_name = "app-server-updater.pid"
  let daemon_pid_file_name = "daemon.pid"
  let daemon_update_pid_file_name = "daemon-updater.pid"
  let operation_lock_file_name = "daemon.lock"
  let settings_file_name = "settings.json"
  let state_dir_name = "app-server-daemon"
  let control_socket_response_timeout_secs = 2
  let daemon_client_name = "codex_app_server_daemon"
  let daemon_initialize_request_id = 1
  let default_update_interval_minutes = 60
  let default_shutdown_grace_seconds = 60
  let check_request = "check?\n"
  let initial_update_delay_secs = 5 * 60
  let restart_retry_interval_ms = 50
  let installer_stderr_tail_bytes = 2 * 1024
  let installer_stderr_drain_timeout_secs = 1
  let install_url_unix = "https://chatgpt.com/codex/install.sh"
  let install_url_windows = "https://chatgpt.com/codex/install.ps1"
  let parallel_hash_buffer_bytes = 8 * 1024 * 1024
  let publish_release_retry_interval_ms = 50
  let publish_release_retry_limit = 100

  (* probe_app_server_version: passive socket probe, version only. *)
  let probe_app_server_version_plan =
    [ "client::probe(socket_path)"; "return probe.app_server_version" ]

  (* Public entry guards: ensure_supported_platform is Ok on
     unix/windows and gates every public daemon entry; the windows
     ensure_remote_control_ready additionally rejects elevated
     processes before Daemon::from_environment. *)
  let ensure_supported_platform ~unix_or_windows =
    if unix_or_windows then Ok ()
    else Error "unsupported platform for codex app-server daemon"

  let public_entry_plan entry =
    [ "ensure_supported_platform()?" ]
    @ (match entry with
       | "ensure_remote_control_ready" ->
           [ "windows: backend::windows::ensure_not_elevated()?";
             "Daemon::from_environment()?.ensure_remote_control_ready()" ]
       | "enable_remote_control_on_socket" ->
           [ "remote_control_client::enable_remote_control_with_connect_retry\
              (socket, connect_timeout, connect_retry_delay)" ]
       | "start_remote_control_pairing" ->
           [ "daemon = Daemon::from_environment()";
             "remote_control_client::start_pairing(daemon.socket_path)" ]
       | "ensure_updates_allowed" ->
           [ "update_policy::ensure_allowed(Daemon::from_environment())" ]
       | _ -> [ entry ])

  (* append_daemon_app_server_context: version best-effort, literal
     "unknown" fallback, exact two-line suffix shape. *)
  let append_daemon_app_server_context ~context ~managed_codex_bin ~version =
    context
    ^ Printf.sprintf "\n\nDaemon used app-server:\n  path: %s\n  version: %s"
        managed_codex_bin
        (Option.value version ~default:"unknown")

  (* set_remote_control_locked: unmanaged-but-running server is a
     hard error before any settings write; same-mode is a no-restart
     path that still re-asserts enable/disable on the live socket
     when a backend exists; a mode change saves settings BEFORE
     stopping the backend, discards pending thread recovery (warn
     only), stops with grace, starts managed, waits ready, then
     ensures the updater (warn only).  Backend kind reported is Pid
     exactly when a backend/version exists. *)
  type remote_mode = Remote_enabled | Remote_disabled

  let remote_mode_is_enabled = function
    | Remote_enabled -> true
    | Remote_disabled -> false

  let set_remote_control_plan ~mode ~settings_enabled ~backend_running
      ~probe_ok =
    let enabled = remote_mode_is_enabled mode in
    if (not backend_running) && probe_ok then
      Error
        "app server is running but is not managed by codex app-server daemon"
    else if settings_enabled = enabled then
      Ok
        ([ "load_settings; running_backend_instance(previous_settings)" ]
        @
        if backend_running then
          [ "wait_until_ready()";
            (match mode with
             | Remote_enabled -> "remote_control_client::enable_remote_control(socket)"
             | Remote_disabled ->
                 "remote_control_client::disable_remote_control(socket)");
            "output(already_status(mode), backend=Pid, version)" ]
        else [ "output(already_status(mode), backend=None, version=None)" ])
    else
      Ok
        ([ "load_settings; running_backend_instance(previous_settings)" ]
        @ (if backend_running then [ "ensure_managed_codex_bin()?" ] else [])
        @ [ "settings.remote_control_enabled = mode; settings.save()" ]
        @
        if backend_running then
          [ "thread_recovery::discard_pending (warn on error)";
            "backend.stop_with_grace(shutdown_grace_seconds)";
            "start_managed_backend(settings)";
            "wait_until_ready()";
            "ensure_managed_updater(settings) (warn on error)";
            "output(status(mode), backend=Pid, version)" ]
        else [ "output(status(mode), backend=None, version=None)" ])

  let discard_recovery_warn err =
    "warning: failed to clear stale recovery before remote-control \
     restart: "
    ^ err

  let ensure_updater_warn err =
    "warning: failed to ensure managed updater after remote-control \
     change: "
    ^ err

  (* running_backend_instance / start_managed_backend(_with_bin) /
     backend_paths(_with_bin): pid backend over BackendPaths
     {codex_bin, pid_file, update_pid_file, remote_control_enabled,
     feature_overrides}; running means starting-or-running. *)
  let backend_paths ~managed_codex_bin ~pid_file ~update_pid_file
      ~remote_control_enabled ~feature_overrides =
    J.Object
      [ ("codexBin", J.String managed_codex_bin);
        ("pidFile", J.String pid_file);
        ("updatePidFile", J.String update_pid_file);
        ("remoteControlEnabled", J.Bool remote_control_enabled);
        ( "featureOverrides",
          J.Array (List.map (fun s -> J.String s) feature_overrides) ) ]

  let running_backend_decision ~is_starting_or_running =
    if is_starting_or_running then "Some(pid_backend(backend_paths))"
    else "None"

  (* current_managed_codex_bin / has_latest_selection_marker: home is
     settings_file.parent().parent(); missing home is the context
     error for the bin but simply false for the marker; the marker
     is package_root/auto-update-version as a regular file. *)
  let daemon_home_of_settings settings_file =
    match dirname settings_file with
    | Some parent -> dirname parent
    | None -> None

  let current_managed_codex_bin settings_file =
    match daemon_home_of_settings settings_file with
    | None -> Error "daemon settings path has no Codex home"
    | Some home -> Ok (join_path home "bin/codex")

  let has_latest_selection_marker ~settings_file ~marker_is_file =
    match daemon_home_of_settings settings_file with
    | None -> false
    | Some home ->
        let _ = home in
        marker_is_file

  let latest_selection_marker_path home =
    join_path (join_path home "packages") "auto-update-version"

  (* managed_codex_version_best_effort: any probe error -> None. *)
  let managed_codex_version_best_effort = function
    | Ok version -> Some version
    | Error _ -> None

  (* open_operation_lock_file: create home (unix), prepare the
     private state directory, then open create/truncate=false/write;
     distinct context wordings for directory vs file failure. *)
  let open_operation_lock_plan ~operation_lock_file =
    [ "parent = operation_lock_file.parent()";
      "unix: create_dir_all(parent.parent())";
      "prepare_private_socket_directory(parent)";
      "OpenOptions create(true) truncate(false) write(true) open" ]
    |> fun steps -> (operation_lock_file, steps)

  let operation_lock_dir_error dir =
    "failed to create daemon state directory " ^ dir

  let operation_lock_open_error file =
    "failed to open daemon operation lock " ^ file

  (* try_lock_file (unix): flock LOCK_EX|LOCK_NB; 0 -> true,
     EWOULDBLOCK -> false (not an error), anything else is the
     context error "failed to lock daemon operation". *)
  type flock_outcome = Flock_acquired | Flock_would_block | Flock_error of string

  let try_lock_file = function
    | Flock_acquired -> Ok true
    | Flock_would_block -> Ok false
    | Flock_error err -> Error ("failed to lock daemon operation: " ^ err)

  (* update_loop run_with_http: legacy pid file routes to migration
     (Cli trigger); otherwise the operation lock is held only for
     the installation-identity + policy check, then manual update
     runs unlocked with foreground cancellation. *)
  let update_run_with_http_plan ~legacy_pid_file =
    if legacy_pid_file then [ "migration::run(http, daemon, Cli)" ]
    else
      [ "acquire_operation_lock (scoped)";
        "ensure current_installation.pid_file == daemon.pid_file";
        "ensure_allowed(daemon, Cli)";
        "drop lock";
        "manual_update::run(http, daemon, foreground_cancellation, Cli)" ]

  let installation_changed_error =
    "daemon installation changed during the update"

  (* request_manual_update: legacy + supported -> migration with
     Manual trigger over a no-request-logging client pool; otherwise
     the socket request path.  Note run_with_http checks only the
     legacy suffix, this checks file_name equality AND support. *)
  let request_manual_update_plan ~legacy_name ~manual_supported =
    if legacy_name && manual_supported then
      [ "RouteAwareClientPool::new_without_request_logging(Other)";
        "migration::run(http, daemon, Manual)" ]
    else [ "manual_update::request(daemon)" ]

  (* request_background_update_check_for loop invariants: 30s
     deadline, biased shutdown/deadline before lock; bail (Ok) when
     auto-update off, not a stable standalone release, or no running
     backend; launch the updater at most once and only when no
     worker is starting/running, resetting the deadline to 30s after
     a launch; CHECK_REQUEST write retries only on NotFound /
     ConnectionRefused with delay doubling from START_POLL_INTERVAL
     capped at 1s, lock dropped during the sleep. *)
  let background_check_bail ~auto_update_enabled ~stable_standalone
      ~backend_running =
    (not auto_update_enabled) || not stable_standalone || not backend_running

  let background_check_retry_delay_ms delay_ms = min 1000 (delay_ms * 2)

  let background_check_plan =
    [ "deadline = now + 30s; delay = 50ms; launched = false";
      "biased select: shutdown -> Ok; deadline -> Ok; acquire lock";
      "bail Ok if !auto_update || !stable_standalone || no backend";
      "if !launched && updater not starting/running: ensure_managed_updater, \
       launched=true, deadline = now + 30s";
      "connect manual-update socket (windows: ensure_non_elevated_peer); \
       write CHECK_REQUEST";
      "NotFound|ConnectionRefused: drop lock, sleep delay, delay=min(2*delay,1s), retry";
      "any other result returns" ]

  (* next_update_delay: disabled -> None; load error -> 60s;
     enabled -> settings.update_interval(60s floor argument). *)
  type updater_settings_load = Load_disabled | Load_enabled of int | Load_error

  let next_update_delay_secs = function
    | Load_disabled -> None
    | Load_enabled interval -> Some interval
    | Load_error -> Some 60

  (* foreground_cancellation: one listener kept through download,
     install and restart retries; unix SIGTERM or Ctrl-C, windows
     Ctrl-C only. *)
  let foreground_cancellation_plan ~windows =
    if windows then [ "ctrl_c() listener" ]
    else [ "SIGTERM listener"; "select terminate.recv vs ctrl_c" ]

  (* selected_release: home from settings path, canonicalize
     package_root/current, release name is its file name (lossy). *)
  let selected_release_plan =
    [ "home = settings_file.parent().parent() or context error";
      "root = managed_install::package_root(home)";
      "release = canonicalize(root/current)";
      "name = release.file_name() or \"managed release has no name\"" ]

  let selected_release_name release_path =
    let name = basename release_path in
    if name = "" || name = "/" then Error "managed release has no name"
    else Ok name

  (* current_updater_identity / reexec_managed_updater: exec replaces
     the process with [app-server daemon pid-update-loop] in the
     state dir; only an exec failure returns, with context. *)
  let reexec_plan ~managed_codex_bin ~state_dir =
    [ "command = " ^ managed_codex_bin ^ " app-server daemon pid-update-loop";
      "set_working_directory(state_dir=" ^ state_dir ^ ")";
      "exec(); on error: failed to replace updater with managed Codex binary "
      ^ managed_codex_bin ]

  let current_updater_identity_error =
    "failed to resolve current updater executable"

  (* cancel_installer (unix): SIGTERM to the process GROUP, 2s for
     the shell trap, SIGKILL to the group while the shell is still
     unreaped (pid cannot be reused), remove install.lock.d only if
     its recorded owner is this shell, then wait.  No pid / pid not
     representable -> no-op. *)
  let cancel_installer_plan ~pid ~lock_owner =
    match pid with
    | None -> []
    | Some pid ->
        [ Printf.sprintf "kill(-%d, SIGTERM)" pid;
          "sleep 2s";
          Printf.sprintf "kill(-%d, SIGKILL)" pid ]
        @ (if lock_owner = Some (string_of_int pid) then
             [ "remove_dir_all(package_root/install.lock.d)" ]
           else [])
        @ [ "child.wait()" ]

  (* fetch_installer_script: non-success status bails with the
     status in the wording; body bytes returned verbatim. *)
  let fetch_installer_script = function
    | Ok body -> Ok body
    | Error status ->
        Error
          (Printf.sprintf
             "standalone Codex updater request failed with status %d" status)

  (* managed_install: update-loop support is probed by running
     [pid-update-loop --help] on the managed bin (older bins may
     serve without owning an updater); resolved bin canonicalizes
     with context; identity is a BLAKE3 digest with path_digest None,
     parallel-hashed only when workers>1 AND a regular file of at
     least 8MiB, pool capped at 4 workers, any pool failure or small
     file falls back to the streaming reader; Interrupted reads
     retry. *)
  let supports_daemon_update_loop_plan =
    [ "supports_daemon_command(codex_bin, [pid-update-loop, --help])" ]

  let resolved_managed_codex_bin_error bin =
    "failed to resolve managed Codex binary " ^ bin

  let executable_identity_plan ~workers ~is_file ~len_bytes =
    let workers = min 4 (max 1 workers) in
    if workers = 1 || not (is_file && len_bytes >= parallel_hash_buffer_bytes)
    then "executable_identity_from_reader (streaming blake3)"
    else
      Printf.sprintf
        "rayon pool %d workers, 8MiB buffers, update_rayon; pool build \
         failure falls back to reader"
        workers

  let managed_codex_file_name ~windows = if windows then "codex.exe" else "codex"
end

(* ---------------------------------------------------------------- *)
(* Remote18: remote_control mod/websocket/client_tracker runtime.    *)
(* ---------------------------------------------------------------- *)

module Remote18 = struct
  let client_idle_timeout_secs = 10 * 60
  let idle_sweep_interval_secs = 30
  (* Transport-event send timeout: 5s, 10ms under cfg(test). *)
  let transport_event_send_timeout_ms ~test = if test then 10 else 5000
  let client_management_timeout_secs = 30
  let pairing_timeout_secs = 30
  let response_body_max_bytes = 4096
  let server_token_refresh_skew_secs = 5 * 60
  let host_device_kind_header = "x-codex-host-device-kind"
  let mac_mini_host_device_kind = "mac_mini"
  let segment_target_bytes = 100 * 1024
  let segment_max_bytes = 150 * 1024
  let reassembled_max_bytes = 100 * 1024 * 1024
  let segment_count_max = 1024
  let segment_assembly_max_count = 128
  let retry_after_jitter_max_millis = 30_000
  let enroll_timeout_secs = 30
  let server_token_refresh_backoff_min_secs = 24
  let server_token_refresh_backoff_max_secs = 36
  let installation_id_header = "x-codex-installation-id"
  let protocol_version = "3"
  let subscribe_cursor_header = "x-codex-subscribe-cursor"
  let websocket_ping_interval_secs = 10
  let websocket_pong_timeout_secs = 60
  (* Three heartbeat intervals of complete silence. *)
  let active_idle_timeout_secs = websocket_ping_interval_secs * 3
  let account_id_retry_interval_secs = 1
  let reconnect_backoff_initial_secs = 5
  let reconnect_backoff_reset_after_secs = 60
  let reconnect_backoff_cap_secs = 30
  let websocket_connect_timeout_secs = 30
  let connection_shutdown_timeout_secs = 5
  let remote_app_server_not_found_detail = "Remote app server not found"

  (* lock_for_request: retry-after is checked BEFORE and AFTER
     acquiring the enrollment lease; requests admitted before an
     overload deadline publishes may finish concurrently. *)
  let lock_for_request_plan =
    [ "check_retry_after()?"; "lease = lock().await"; "check_retry_after()?" ]

  let check_retry_after ~retry_at ~now =
    match retry_at with
    | Some retry_at when retry_at > now ->
        Error (Printf.sprintf "retry_deferred(retry_at=%d)" retry_at)
    | _ -> Ok ()

  (* ensure_remote_control_allowed_io wraps the requirements error
     as PermissionDenied, preserving the message. *)
  let ensure_remote_control_allowed_io = function
    | Ok () -> Ok ()
    | Error err -> Error ("PermissionDenied: " ^ err)

  (* enable_with_preference order: requirements gate -> sqlite state
     db present (else Unavailable + warn) -> auth ensure_current
     (else AuthenticationChanged) -> desired-state transition where
     a None preference inherits an existing Some(true) persistence
     preference -> already Connected/Connecting returns current
     status unchanged, otherwise publish Connecting. *)
  type enable_outcome =
    | Enable_disabled_by_requirements of string
    | Enable_unavailable
    | Enable_authentication_changed
    | Enable_status of string

  let enable_with_preference ~allowed ~state_db ~auth_current ~preference
      ~current_preference ~connection_status =
    if not allowed then
      Enable_disabled_by_requirements "disabled by requirements"
    else if not state_db then Enable_unavailable
    else if not auth_current then Enable_authentication_changed
    else
      let effective =
        match preference with
        | Some _ -> preference
        | None -> if current_preference = Some true then Some true else None
      in
      let _ = effective in
      if connection_status = "connected" || connection_status = "connecting"
      then Enable_status connection_status
      else Enable_status "connecting"

  let enable_unavailable_warn =
    "remote control cannot be enabled because sqlite state db is unavailable"

  (* transition_disabled always publishes Disabled (even if already
     disabled); desired-state change is only logged. *)
  let transition_disabled_plan =
    [ "desired_state = Disabled (send_if_modified)";
      "publish_status(Disabled)" ]

  (* load_or_enroll_server: target normalized first; ReuseOrCreate
     reuses the in-memory enrollment only for the same account, then
     the persisted enrollment under the persistence read lock (server
     name overwritten with the current one); ReplaceExisting skips
     both; fresh enrollment checks retry-after, races shutdown
     (Interrupted "remote control is shutting down", biased), and
     records retry-after from the result.  Pairing variant persists
     a created enrollment BEFORE publishing it in memory; a reused
     one is published without saving. *)
  type enrollment_selection = Reuse_or_create | Replace_existing

  let load_or_enroll_plan ~selection ~current_same_account ~persisted
      ~pairing =
    let reuse =
      match selection with
      | Replace_existing -> []
      | Reuse_or_create ->
          if current_same_account then [ "return (current, created=false)" ]
          else if persisted then
            [ "persistence read_lock";
              "load persisted; server_name = current; return (it, false)" ]
          else [ "persistence read_lock; no persisted enrollment" ]
    in
    reuse
    @ [ "check_retry_after()?";
        "biased select shutdown(Interrupted) vs enroll_pairing_server";
        "record_retry_after(result); return (enrollment, created=true)" ]
    @
    if pairing then
      [ "pairing: if created save_enrollment then publish; else publish only" ]
    else []

  let shutting_down_error = "Interrupted: remote control is shutting down"

  (* pairing_persistence_key: when required and unset, the app-server
     client name becomes the key (absent name is pairing-unavailable);
     once set it is sticky. *)
  let pairing_persistence_key ~required ~current ~client_name =
    if required && current = None then
      match client_name with
      | None ->
          Error
            "InvalidInput: remote control pairing is unavailable until \
             enrollment completes"
      | Some name -> Ok (Some name)
    else Ok current

  let pairing_disabled_error =
    "InvalidInput: remote control pairing requires remote control to be \
     enabled"

  let pairing_unavailable_error =
    "InvalidInput: remote control pairing is unavailable until enrollment \
     completes"

  (* enroll_pairing_server: one auth-recovery retry -- on auth error,
     recover; failure returns the ORIGINAL error, success reloads
     auth (reload failure is pairing-unavailable), rechecks
     retry-after, and enrolls once more. *)
  let enroll_pairing_plan ~first ~recovery =
    match first with
    | `Ok -> [ "return enrollment" ]
    | `Other_error -> [ "return original error" ]
    | `Auth_error ->
        if recovery then
          [ "recover_remote_control_auth";
            "reload auth (failure: pairing_unavailable)";
            "check_retry_after()?";
            "enroll_remote_control_server (second attempt)" ]
        else [ "return original auth error" ]

  (* remote_control_pairing_status_code: exactly one of the two code
     fields, distinct both/neither wordings. *)
  let pairing_status_code ~pairing_code ~manual_pairing_code =
    match (pairing_code, manual_pairing_code) with
    | Some code, None -> Ok ("pairingCode", code)
    | None, Some code -> Ok ("manualPairingCode", code)
    | Some _, Some _ ->
        Error
          "InvalidInput: remote control pairing status accepts either \
           pairingCode or manualPairingCode, not both"
    | None, None ->
        Error
          "InvalidInput: remote control pairing status requires \
           pairingCode or manualPairingCode"

  (* refresh_pairing_enrollment: retry-after first; auth-error
     refresh recovers and retries only when the recovered account
     matches the enrollment account, otherwise the server token is
     cleared and the result is pairing-unavailable; a still-auth
     error after retry also clears the token; replacing the current
     enrollment must match (same account/server/environment) or the
     whole refresh is pairing-unavailable; retry-after recorded
     last. *)
  let refresh_pairing_plan =
    [ "check_retry_after()?";
      "refresh_remote_control_server";
      "on auth error: recover; same account -> reload + recheck + refresh \
       again; else clear token + pairing_unavailable";
      "still auth error -> clear_server_token";
      "replace_current_enrollment must match else pairing_unavailable";
      "record_retry_after(refresh_result)" ]

  (* clear_pairing_server_token / publish / replace / same: identity
     is (account_id, server_id, environment_id) -- a refresh rotates
     only the bearer, so token difference does not break sameness. *)
  type enrollment_id = {
    account_id : string;
    server_id : string;
    environment_id : string;
  }

  let same_remote_control_enrollment a b =
    a.account_id = b.account_id && a.server_id = b.server_id
    && a.environment_id = b.environment_id

  let replace_current_enrollment ~current ~next =
    match current with
    | Some cur when same_remote_control_enrollment cur next -> (Some next, true)
    | _ -> (current, false)

  let clear_pairing_server_token ~current ~enrollment =
    let next, replaced = replace_current_enrollment ~current ~next:enrollment in
    if replaced then Ok next else Error pairing_unavailable_error

  (* Status with a forced connection status: Disabled clears
     environment_id, every other status preserves it. *)
  let status_with_connection_status ~status ~environment_id =
    if status = "disabled" then None else environment_id

  (* Websocket state: server_envelopes flattens per-stream buffers;
     invalidating a stream drops only its completed-chunk cursor,
     invalidating a client drops every cursor for that client;
     client_message_key exists only for ClientMessageChunk events
     carrying a seq_id. *)
  let invalidate_client_message_stream cursors ~client_id ~stream_id =
    List.filter (fun (c, s) -> not (c = client_id && s = Some stream_id)) cursors

  let invalidate_client_message_client cursors ~client_id =
    List.filter (fun (c, _) -> c <> client_id) cursors

  let client_message_key ~is_chunk ~seq_id ~client_id ~stream_id =
    match (is_chunk, seq_id) with
    | true, Some seq -> Some ((client_id, stream_id), seq)
    | _ -> None

  (* Waits: client-name oneshot races shutdown (both sender-drop and
     shutdown are Err); preference retry wakes on shutdown=false,
     desired-state change (ok-ness), or the 1s account-id retry
     interval=true; wait_until_enabled waits for is_enabled. *)
  let wait_for_client_name_plan ~has_receiver =
    if has_receiver then
      [ "select shutdown -> Err; receiver Ok(name) -> Some(name); \
         receiver Err -> Err" ]
    else [ "Ok(None)" ]

  let wait_for_preference_retry_plan =
    [ "shutdown -> false";
      "desired_state changed -> changed.is_ok()";
      "sleep 1s (account-id retry interval) -> true" ]

  let transition_unknown_to ~current ~next =
    if current = "unknown" then next else current

  (* run_connection: auth owner must be current before anything;
     writer (ping 10s) + reader (pong timeout 60s) join set; biased
     end reasons shutdown > auth-owner-changed > disabled (publishes
     Disabled; watch closed is its own reason) > worker stopped;
     reconnect attempt resets only when the connection lived at
     least the 60s reset window; shutdown token cancelled before
     joining workers with the 5s timeout. *)
  type connection_end =
    | End_shutdown
    | End_auth_owner_changed
    | End_disabled
    | End_enabled_watch_closed
    | End_worker_stopped

  let connection_end_name = function
    | End_shutdown -> "Shutdown"
    | End_auth_owner_changed -> "AuthOwnerChanged"
    | End_disabled -> "Disabled"
    | End_enabled_watch_closed -> "EnabledWatchClosed"
    | End_worker_stopped -> "ConnectionWorkerStopped"

  let run_connection_plan ~owner_current ~lived_secs =
    if not owner_current then ([], End_auth_owner_changed, false)
    else
      ( [ "client_tracker.auth = owner";
          "spawn run_server_writer(ping_interval=10s)";
          "spawn run_websocket_reader(pong_timeout=60s)";
          "biased select end reason";
          "cancel shutdown_token";
          "join_connection_workers(timeout=5s)" ],
        End_worker_stopped,
        lived_secs >= reconnect_backoff_reset_after_secs )

  (* join_connection_workers: drain within timeout, else warn with
     the remaining count, abort_all, then drain unconditionally. *)
  let join_connection_workers_plan ~drained_in_time ~remaining =
    if drained_in_time then [ "drain_join_set" ]
    else
      [ Printf.sprintf
          "warn timed out waiting for remote control connection workers \
           to stop; aborting (remaining=%d)"
          remaining;
        "abort_all"; "drain_join_set" ]

  (* Writer/reader wrappers only log: error vs stopped wordings. *)
  let writer_end_log = function
    | Some err -> "remote control websocket writer disconnected, err: " ^ err
    | None -> "remote control websocket writer was stopped"

  let reader_end_log = function
    | Some err -> "remote control websocket reader disconnected, err: " ^ err
    | None -> "remote control websocket reader was stopped"

  (* set_remote_control_header: invalid header value is InvalidInput
     naming the header; insert replaces any existing value. *)
  let set_remote_control_header ~name ~value ~valid =
    if valid then Ok (name, value)
    else
      Error
        (Printf.sprintf "InvalidInput: invalid remote control header `%s`: \
                         invalid header value"
           name)

  (* wait_for_auth_change sleeps the server retry delay BEFORE
     waiting for the change, so a change during the delay is still
     observed afterwards via the watch version. *)
  let wait_for_auth_change_plan ~server_retry_delay_secs =
    (match server_retry_delay_secs with
     | Some d -> [ Printf.sprintf "sleep %ds" d ]
     | None -> [])
    @ [ "auth_change_rx.changed().await" ]

  (* prepare_remote_control_enrollment order: no state db clears the
     enrollment + NotFound; auth load failure clears enrollment and
     environment only on auth errors; enrollment for another account
     is Interrupted; target is overwritten on the kept enrollment;
     environment published from kept or loaded enrollment; missing
     enrollment loads persisted (server name overwritten) then
     enroll-and-persist ReuseOrCreate; a due token refresh that 404s
     replaces the enrollment, auth error recovers-then-retries via
     an Other error suffix, unrecovered auth error clears the token. *)
  let prepare_enrollment_plan =
    [ "no state_db: enrollment=None; NotFound remote control requires \
       sqlite state db";
      "load auth; auth error clears enrollment + environment_id";
      "enrollment account mismatch: Interrupted enrollment belongs to \
       another remote session";
      "enrollment.remote_control_target = target; publish environment_id";
      "if none: persistence read_lock, load persisted, publish env, \
       overwrite server_name";
      "enroll_and_persist(ReuseOrCreate)";
      "missing after enroll: Other missing remote control enrollment \
       after enrollment step";
      "if should_refresh: refresh; 404 -> enroll_and_persist\
       (ReplaceExisting); auth+recovered -> Other \"{err}; retrying \
       after auth recovery\"; auth+unrecovered -> clear token, return err"
    ]

  let missing_enrollment_error =
    "Other: missing remote control enrollment after enrollment step"

  let missing_before_refresh_error =
    "Other: missing remote control enrollment before server refresh"

  (* Missing-remote-app-server is exactly HTTP 404 whose JSON body
     detail equals the constant; any other 404 is a plain failure. *)
  let websocket_response_reports_missing ~status ~detail =
    status = 404 && detail = Some remote_app_server_not_found_detail

  (* replace/clear-if-matches: no state db is NotFound before the
     lease; a non-matching current enrollment is Ok(()) no-op for
     replace but an Other error for clear; clear only clears when
     the current token still equals the failed one. *)
  let replace_if_matches_plan ~state_db ~matches =
    if not state_db then
      Error "NotFound: remote control requires sqlite state db"
    else if not matches then Ok [ "no-op: enrollment no longer current" ]
    else
      Ok
        [ "lock_for_request lease";
          "enroll_and_persist(ReplaceExisting)";
          "record_retry_after(result)" ]

  let clear_token_if_matches ~matches ~token_still_current =
    if not matches then
      Error
        "Other: missing remote control enrollment after websocket auth \
         failure"
    else Ok token_still_current

  (* enroll_and_persist: ReuseOrCreate with an enrollment is a no-op
     BEFORE the desired-state check; disabled desired state is
     Interrupted before any network enroll. *)
  let enroll_and_persist_plan ~selection ~has_enrollment ~desired_enabled =
    match selection with
    | Reuse_or_create when has_enrollment -> Ok [ "return Ok(())" ]
    | _ ->
        if not desired_enabled then
          Error "Interrupted: remote control disabled before enrollment"
        else
          Ok
            [ "enroll_remote_control_server (auth recovery retry)";
              "save_enrollment persistence";
              "publish enrollment + environment_id" ]

  (* Client tracker: liveness is strict < 10min idle; a live
     controller additionally is not a backend_ relay client and not
     disconnect-cancelled; begin_client_activity samples now once
     and clears retried_with_controller when no controller is live
     at that instant; refresh stamps that same instant. *)
  let client_is_alive ~idle_secs = idle_secs < client_idle_timeout_secs

  let is_live_controller ~client_id ~disconnect_cancelled ~idle_secs =
    (not (starts_with "backend_" client_id))
    && (not disconnect_cancelled)
    && client_is_alive ~idle_secs

  let begin_client_activity ~retried_with_controller ~has_controller =
    if retried_with_controller && not has_controller then false
    else retried_with_controller

  (* run_client_outbound: select disconnect / writer queue / pong
     status; send races disconnect; any break cancels the disconnect
     token and returns (connection_id, (client_id, stream_id)). *)
  let run_client_outbound_plan =
    [ "loop select: disconnect -> break; writer_rx -> ServerMessage; \
       status changed -> Pong (err -> break)";
      "send QueuedServerEnvelope racing disconnect; send err -> break";
      "disconnect_token.cancel(); return (connection_id, key)" ]

  (* remove_client also drops the legacy stream mapping only when it
     still points at the removed stream. *)
  let remove_client_plan ~legacy_points_here =
    [ "clients.remove(key)" ]
    @ (if legacy_points_here then [ "legacy_stream_ids.remove(client)" ] else [])

  (* send_transport_event: ConnectionClosed takes the dedicated
     unbounded path; every other event is bounded by the send
     timeout and both drop and timeout become Stopped with distinct
     warns naming the event. *)
  let transport_event_name = function
    | "opened" -> "connection_opened"
    | "closed" -> "connection_closed"
    | "incoming" -> "incoming_message"
    | "daemon_shutdown" -> "daemon_shutdown"
    | other -> other

  let send_transport_event_plan event =
    if event = "closed" then [ "send_connection_closed (unbounded)" ]
    else
      [ Printf.sprintf "timeout(%dms, transport_event_tx.send(%s))"
          (transport_event_send_timeout_ms ~test:false)
          (transport_event_name event);
        "receiver dropped -> warn + Stopped; timeout -> warn + Stopped" ]

  (* record_inbound_message_delivery only after app-server actually
     received the message (timed forwarding can fail), and only when
     a seq_id exists and the client is still tracked. *)
  let record_inbound_delivery ~seq_id ~client_tracked =
    match seq_id with Some _ when client_tracked -> true | _ -> false

  (* spawn_connection_closed forwards on a fresh task so a full
     queue cannot block the caller; drop is Stopped. *)
  let spawn_connection_closed_plan =
    [ "spawn: transport_event_tx.send(ConnectionClosed) unbounded";
      "receiver dropped -> warn connection_closed + Stopped" ]

  (* Only an initialize REQUEST starts a connection; notifications
     and responses with that method name do not exist on the wire
     shape checked here. *)
  let message_starts_connection ~is_request ~method_ =
    is_request && method_ = "initialize"
end
