(* Completeness deepening round 2: behavioral 1:1 transcription of
   the thread/turn main-path request-processor modules that
   previously carried only the generic inventory note
   (openai/codex 52baeae, codex-rs/app-server/src/request_processors/).
   Pure logic, validation order, error wording, decision tables and
   the synchronous state machines behind the async shells; live
   core/sqlite/network backends stay registered in COVERAGE.md.
   Sections: rollout, thread_memory, workspace_switching,
   git_processor, thread_input, memory_status, resume_permit,
   environment_processor, thread_summary, thread_enrichment,
   thread_list_state, search, persisted_resume_settings,
   thread_read_state, token_usage_replay, thread_sections,
   initialize_processor.  fs_processor + fs unique_directory live in
   codex_appserver_fs_unique_directory_semantics.ml and protocol
   v2/shared in codex_appserver_protocol_shared_semantics.ml. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let trim = String.trim

let contains_substring needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join_path parts =
  List.fold_left
    (fun acc part ->
      if acc = "" then part
      else if acc.[String.length acc - 1] = '/' then acc ^ part
      else acc ^ "/" ^ part)
    "" parts

(* ---------- rollout.rs ---------- *)
(* rollout/compress only runs against the local thread store; any
   other store is method_not_found "<op> is not supported yet"
   (thread_processor::unsupported_thread_store_operation).  The
   local arm spawns the compression worker with the Rpc trigger
   and answers the empty RolloutCompressResponse immediately. *)

type rollout_compress_decision =
  | Spawn_compression_worker of { codex_home : string; trigger : string }
  | Rollout_compress_unsupported of J.t

let rollout_compress ~is_local_thread_store ~codex_home =
  if not is_local_thread_store then
    Rollout_compress_unsupported
      (E.method_not_found "rollout/compress is not supported yet")
  else
    Spawn_compression_worker { codex_home; trigger = "rpc" }

let rollout_compress_response = J.Object []

(* ---------- thread_memory.rs ---------- *)
(* thread/memory/read: summary only when the MemoryTool feature and
   memories.use_memories are both on, read from the loaded thread's
   resolved memory version directory, no fallback; a missing file
   or a whitespace-only summary reads as None. *)

let memory_version_directory = function
  | "v1" -> Some "memories"
  | "v2" -> Some "memories_v2"
  | _ -> None

let thread_memory_summary_path ~codex_home ~version =
  Option.map
    (fun dir -> join_path [ codex_home; dir; "memory_summary.md" ])
    (memory_version_directory version)

let thread_memory_read_summary ~memory_tool_enabled ~use_memories
    ~file_contents =
  if not (memory_tool_enabled && use_memories) then None
  else
    match file_contents with
    | Some summary when trim summary <> "" -> Some summary
    | _ -> None

let thread_memory_read_response summary =
  J.Object [ ("summary", J.opt_string summary) ]

(* ---------- thread_processor/workspace_switching.rs ---------- *)
(* unload_for_workspace_switch: bounded 10s shutdown of every
   thread, finalize + thread/closed per completed thread in report
   order, then refuse the switch while any submit failed, any
   shutdown timed out, or any runtime is still listed (a delegated
   child may have started during shutdown). *)

let workspace_switch_shutdown_timeout_secs = 10

type workspace_switch_report = {
  completed : string list;
  submit_failed : string list;
  timed_out : string list;
  still_listed : string list;
}

let workspace_switch_unload report =
  let notifications =
    List.map
      (fun thread_id ->
        ( "thread/closed",
          J.Object [ ("threadId", J.String thread_id) ] ))
      report.completed
  in
  if
    report.submit_failed <> [] || report.timed_out <> []
    || report.still_listed <> []
  then
    ( notifications,
      Error
        (E.internal_error
           "Some threads are still running; retry the workspace switch") )
  else (notifications, Ok ())

(* ---------- git_processor.rs ---------- *)
(* git/diffToRemote: sha+diff pass through; a None from the git
   backend is invalid_request with the cwd in Rust Debug form. *)

let rust_debug_path cwd = Printf.sprintf "%S" cwd

let git_diff_to_remote ~cwd backend_result =
  match backend_result with
  | Some (sha, diff) ->
      Ok
        (J.Object [ ("sha", J.String sha); ("diff", J.String diff) ])
  | None ->
      Error
        (E.invalid_request
           (Printf.sprintf
              "failed to compute git diff to remote for cwd: %s"
              (rust_debug_path cwd)))

(* ---------- thread_input.rs ---------- *)
(* Direct app-server input is refused only for multi-agent v2/v3
   runtime sub-agents spawned from a thread; every other version or
   source accepts.  uses_v2_runtime = V2 | V3. *)

let direct_input_to_multi_agent_v2_subagent_error =
  "direct app-server input is not allowed for multi-agent v2 sub-agents"

let multi_agent_uses_v2_runtime = function
  | Some ("v2" | "v3") -> true
  | _ -> false

(* session_source is the wire/domain kind tag: "cli", "vscode",
   "exec", "mcp", "unknown", "subAgent:threadSpawn",
   "subAgent:review", "subAgent:compact", "subAgent:memoryConsolidation",
   "subAgent:other", "internal:...". *)
let can_accept_direct_input ~multi_agent_version ~session_source =
  (not (multi_agent_uses_v2_runtime multi_agent_version))
  || session_source <> "subAgent:threadSpawn"

let ensure_direct_input_allowed ~multi_agent_version ~session_source =
  if can_accept_direct_input ~multi_agent_version ~session_source then
    Ok ()
  else Error (E.invalid_request direct_input_to_multi_agent_v2_subagent_error)

(* ---------- memory_status.rs ---------- *)
(* memory/status: minConsolidatedThreads defaults to 20 and must be
   in 1..=4096 (validated before the db is touched); then sqlite,
   v2 store open, progress read, v1 workspace probe, in that order.
   Fresh profiles (no v1 workspace) are v2-ready immediately;
   otherwise readiness needs count >= minimum and a valid v2
   summary. *)

let memory_status_default_minimum = 20

let is_valid_v2_summary summary =
  let lines = String.split_on_char '\n' summary in
  (match lines with "v1" :: _ -> true | _ -> false)
  && String.length summary < 10_000
  && List.for_all
       (fun heading -> List.exists (fun line -> trim line = heading) lines)
       [
         "## User Profile";
         "## User preferences";
         "## General Tips";
         "## What's in Memory";
       ]

type memory_status_inputs = {
  min_consolidated_threads : int option;
  state_db_available : bool;
  v2_store_error : string option;
  consolidated_count : (int, string) result;
  summary : string option;
  has_v1_workspace : (bool, string) result;
}

let memory_status inputs =
  let minimum =
    Option.value inputs.min_consolidated_threads
      ~default:memory_status_default_minimum
  in
  if minimum < 1 || minimum > 4096 then
    Error
      (E.invalid_params
         "minConsolidatedThreads must be between 1 and 4096")
  else if not inputs.state_db_available then
    Error (E.internal_error "sqlite state db unavailable for memory status")
  else
    match inputs.v2_store_error with
    | Some error ->
        Error
          (E.internal_error
             (Printf.sprintf "failed to open v2 memory state: %s" error))
    | None -> (
        match inputs.consolidated_count with
        | Error error ->
            Error
              (E.internal_error
                 (Printf.sprintf "failed to read memory progress: %s" error))
        | Ok count -> (
            match inputs.has_v1_workspace with
            | Error error ->
                Error
                  (E.internal_error
                     (Printf.sprintf
                        "failed to check v1 memory workspace: %s" error))
            | Ok has_v1 ->
                let ready =
                  (not has_v1)
                  || (count >= minimum
                     &&
                     match inputs.summary with
                     | Some summary -> is_valid_v2_summary summary
                     | None -> false)
                in
                Ok
                  (J.Object
                     [
                       ("v2ConsolidatedThreads", J.int count);
                       ("v2Ready", J.Bool ready);
                     ])))

(* ---------- thread_processor/resume_permit.rs ---------- *)
(* Only a canonical thread id spelling can share the resume permit:
   force_exclusive, an inline history, or a path all force the
   exclusive list ordering, as does a non-canonical (alias/UUID
   variant) spelling.  Agent-owned, unknown and parent-linked
   sources likewise retain exclusive ordering. *)

let resume_permit_shared ~force_exclusive ~has_history ~has_path
    ~requested_id ~canonical_id =
  (not force_exclusive) && (not has_history) && (not has_path)
  &&
  match canonical_id with
  | Some canonical -> canonical = requested_id
  | None -> false

let resume_permit_check_id ~requested_id ~actual_id =
  match requested_id with
  | Some requested when requested <> actual_id ->
      Error
        (E.invalid_request
           "thread source changed during resume; retry with the current \
            thread ID or path")
  | _ -> Ok ()

let is_non_root_agent_source session_source =
  let starts prefix =
    String.length session_source >= String.length prefix
    && String.sub session_source 0 (String.length prefix) = prefix
  in
  starts "internal:" || starts "subAgent:"

let source_kind_can_share ~session_source ~parent_thread_id =
  parent_thread_id = None
  && (not (is_non_root_agent_source session_source))
  && session_source <> "unknown"

let source_can_share ~attached_to_thread_id ~session_source
    ~parent_thread_id =
  attached_to_thread_id = None
  && source_kind_can_share ~session_source ~parent_thread_id

(* ---------- environment_processor.rs ---------- *)
(* environment/add: required skills default to [], the bearer token
   becomes the Authorization header ahead of X-Request-ID, connect
   timeout is milliseconds; upsert failures are invalid_request.
   environment/info: unknown id is invalid_request, probe failure
   is internal_error.  environment/status never errors: unknown
   ids report status unknown with the same wording as info. *)

let environment_add_options ~exec_server_url ~connect_timeout_ms
    ~auth_bearer_token ~websocket_request_id ~skills_required =
  let headers =
    (match auth_bearer_token with
     | Some token -> [ ("Authorization", "Bearer " ^ token) ]
     | None -> [])
    @
    match websocket_request_id with
    | Some request_id -> [ ("X-Request-ID", request_id) ]
    | None -> []
  in
  ( exec_server_url,
    connect_timeout_ms,
    headers,
    Option.value skills_required ~default:[] )

let environment_unknown_id_error environment_id =
  E.invalid_request
    (Printf.sprintf "unknown environment id `%s`" environment_id)

let environment_info ~environment_id ~known ~probe =
  if not known then Error (environment_unknown_id_error environment_id)
  else
    match probe with
    | Error err ->
        Error
          (E.internal_error
             (Printf.sprintf
                "failed to get info for environment `%s`: %s"
                environment_id err))
    | Ok (shell_name, shell_path, cwd) ->
        Ok
          (J.Object
             [
               ( "shell",
                 J.Object
                   [
                     ("name", J.String shell_name);
                     ("path", J.String shell_path);
                   ] );
               ("cwd", J.String cwd);
             ])

(* observed: "ready" | "pending" | "disconnected:<error>" | None *)
let environment_status ~environment_id ~observed =
  let status, error =
    match observed with
    | Some "ready" -> ("ready", None)
    | Some "pending" -> ("pending", None)
    | Some other
      when String.length other > 13
           && String.sub other 0 13 = "disconnected:" ->
        ( "disconnected",
          Some (String.sub other 13 (String.length other - 13)) )
    | _ ->
        ( "unknown",
          Some
            (Printf.sprintf "unknown environment id `%s`" environment_id)
        )
  in
  J.Object
    [ ("status", J.String status); ("error", J.opt_string error) ]

(* ---------- thread_summary.rs ---------- *)
(* Spawn-agent metadata merges into a threadSpawn source only, new
   values winning over existing ones; both-None is the identity.
   Thread settings pin multiAgentMode to explicitRequestOnly and
   environments to the snapshot selections; a non-UTF8 cwd is an
   internal error.  thread/started clears turns. *)

type spawn_source = {
  parent_thread_id : string;
  depth : int;
  agent_path : string option;
  agent_nickname : string option;
  agent_role : string option;
}

let with_thread_spawn_agent_metadata ~source ~agent_nickname ~agent_role =
  if agent_nickname = None && agent_role = None then source
  else
    match source with
    | Some spawn ->
        Some
          {
            spawn with
            agent_nickname =
              (match agent_nickname with
               | Some _ -> agent_nickname
               | None -> spawn.agent_nickname);
            agent_role =
              (match agent_role with
               | Some _ -> agent_role
               | None -> spawn.agent_role);
          }
    | None -> None

let thread_cwd_for_api cwd_utf8 =
  match cwd_utf8 with
  | Some cwd -> Ok cwd
  | None ->
      Error
        (E.internal_error
           "cannot encode thread cwd: path contains invalid UTF-8")

let thread_settings_multi_agent_mode = "explicitRequestOnly"

let thread_started_notification thread_json =
  match thread_json with
  | J.Object fields ->
      J.Object
        [
          ( "thread",
            J.Object
              (List.map
                 (fun (k, v) -> if k = "turns" then (k, J.Array []) else (k, v))
                 fields) );
        ]
  | other -> J.Object [ ("thread", other) ]

(* ---------- thread_enrichment.rs ---------- *)
(* Loaded-thread enrichment: a watched status wins and NotLoaded
   short-circuits; for threadSpawn sources the agent status then
   drives the thread status (running -> active only when unwatched,
   pendingInit/interrupted/completed -> idle only when unwatched,
   errored -> systemError always, shutdown/notFound -> notLoaded
   and canAcceptDirectInput is left untouched). *)

type enrichment_outcome = {
  status : string;
  apply_view_settings : bool;
  set_can_accept_direct_input : bool;
}

let enrich_loaded_thread ~watched_status ~is_thread_spawn ~agent_status
    ~current_status =
  match watched_status with
  | Some "notLoaded" ->
      {
        status = "notLoaded";
        apply_view_settings = false;
        set_can_accept_direct_input = false;
      }
  | _ ->
      let base =
        match watched_status with
        | Some status -> status
        | None -> current_status
      in
      if not is_thread_spawn then
        {
          status = base;
          apply_view_settings = true;
          set_can_accept_direct_input = false;
        }
      else
        let unwatched = watched_status = None in
        (match agent_status with
         | "running" ->
             {
               status = (if unwatched then "active" else base);
               apply_view_settings = true;
               set_can_accept_direct_input = true;
             }
         | "pendingInit" | "interrupted" | "completed" ->
             {
               status = (if unwatched then "idle" else base);
               apply_view_settings = true;
               set_can_accept_direct_input = true;
             }
         | "errored" ->
             {
               status = "systemError";
               apply_view_settings = true;
               set_can_accept_direct_input = true;
             }
         | "shutdown" | "notFound" ->
             {
               status = "notLoaded";
               apply_view_settings = true;
               set_can_accept_direct_input = false;
             }
         | _ ->
             {
               status = base;
               apply_view_settings = true;
               set_can_accept_direct_input = true;
             })

(* ---------- thread_list_state.rs ---------- *)
(* A 1024-permit semaphore: a shared resume probe holds 1 permit,
   an exclusive writer holds all 1024.  Probes reserve FIFO order
   at acquire time; upgrading waits for its reservation turn, so
   upgrades complete in probe order even when a later probe
   finishes first, and writers queue behind every earlier probe.
   This is the synchronous accounting/ordering model of that
   state machine. *)

let thread_list_permits = 1024

type thread_list_state = {
  mutable available : int;
  mutable probe_queue : int list; (* FIFO reservation order *)
  mutable next_probe : int;
  mutable writer_waiting : bool;
}

let thread_list_state_new () =
  {
    available = thread_list_permits;
    probe_queue = [];
    next_probe = 0;
    writer_waiting = false;
  }

(* Shared probe: 1 permit plus a FIFO reservation.  None when the
   semaphore is exhausted (an exclusive writer holds it all). *)
let thread_list_acquire_shared state =
  if state.available < 1 then None
  else begin
    state.available <- state.available - 1;
    let id = state.next_probe in
    state.next_probe <- id + 1;
    state.probe_queue <- state.probe_queue @ [ id ];
    Some id
  end

let thread_list_is_shared permit_count = permit_count = 1

(* finish_probe drops the reservation and the admission guard; the
   1 permit stays held until upgrade or drop. *)
let thread_list_finish_probe state probe_id =
  state.probe_queue <-
    List.filter (fun id -> id <> probe_id) state.probe_queue

(* Upgrade drops the probe's own permit, then re-acquires all
   1024; it is grantable only at the head of the probe queue once
   every permit is back (concurrent upgraders have all dropped
   theirs, so FIFO order decides who proceeds). *)
let thread_list_upgrade_ready state probe_id =
  match state.probe_queue with
  | head :: _ -> head = probe_id && state.available = thread_list_permits
  | [] -> false

let thread_list_upgrade state probe_id =
  if not (List.mem probe_id state.probe_queue) then
    Error (E.internal_error "missing probe reservation")
  else if thread_list_upgrade_ready state probe_id then begin
    state.probe_queue <-
      List.filter (fun id -> id <> probe_id) state.probe_queue;
    state.available <- 0;
    Ok thread_list_permits
  end
  else Error (E.internal_error "probe upgrade not yet grantable")

let thread_list_release state permit_count =
  state.available <- state.available + permit_count

let thread_list_acquire_exclusive state =
  if state.available = thread_list_permits && state.probe_queue = [] then
    begin
      state.available <- 0;
      Some thread_list_permits
    end
  else begin
    state.writer_waiting <- true;
    None
  end

let thread_list_acquire_error err =
  E.internal_error
    (Printf.sprintf "failed to acquire thread list state permit: %s" err)

(* ---------- search.rs ---------- *)
(* fuzzyFileSearch: a supplied cancellation token cancels the
   previous pending search for that token and registers a fresh
   flag; the empty query short-circuits to no files; completion
   only unregisters when the registered flag is still its own.
   Sessions: empty sessionId and update-after-stop/before-start
   are invalid_request; stop is idempotent. *)

type search_processor = {
  mutable pending : (string * int) list; (* token -> flag generation *)
  mutable next_generation : int;
  mutable cancelled : int list;
  mutable sessions : string list;
}

let search_processor_new () =
  { pending = []; next_generation = 0; cancelled = []; sessions = [] }

let fuzzy_search_begin processor ~cancellation_token =
  match cancellation_token with
  | None ->
      let generation = processor.next_generation in
      processor.next_generation <- generation + 1;
      generation
  | Some token ->
      (match List.assoc_opt token processor.pending with
       | Some existing -> processor.cancelled <- existing :: processor.cancelled
       | None -> ());
      let generation = processor.next_generation in
      processor.next_generation <- generation + 1;
      processor.pending <-
        (token, generation)
        :: List.remove_assoc token processor.pending;
      generation

let fuzzy_search_query_is_empty query = query = ""

let fuzzy_search_finish processor ~cancellation_token ~generation =
  match cancellation_token with
  | None -> ()
  | Some token -> (
      match List.assoc_opt token processor.pending with
      | Some current when current = generation ->
          processor.pending <- List.remove_assoc token processor.pending
      | _ -> ())

let fuzzy_session_start processor ~session_id ~start_result =
  if session_id = "" then
    Error (E.invalid_request "sessionId must not be empty")
  else
    match start_result with
    | Error err ->
        Error
          (E.internal_error
             (Printf.sprintf
                "failed to start fuzzy file search session: %s" err))
    | Ok () ->
        processor.sessions <-
          session_id
          :: List.filter (fun id -> id <> session_id) processor.sessions;
        Ok (J.Object [])

let fuzzy_session_update processor ~session_id =
  if List.mem session_id processor.sessions then Ok (J.Object [])
  else
    Error
      (E.invalid_request
         (Printf.sprintf "fuzzy file search session not found: %s"
            session_id))

let fuzzy_session_stop processor ~session_id =
  processor.sessions <-
    List.filter (fun id -> id <> session_id) processor.sessions;
  J.Object []

(* ---------- persisted_resume_settings.rs ---------- *)
(* Resume settings reconstruction from rollout history.  A settings
   snapshot owned by this thread wins, preferring a legacy
   (unattributed) update that followed the owner's checkpoint;
   foreign-owned snapshots reset that legacy candidate.  Without an
   owned snapshot the latest turn context or settings event wins,
   the reviewer falls back to earlier history, and only an
   unattributed built-in read-only profile is portable. *)

type settings_snapshot = {
  approval_policy : string;
  approvals_reviewer : string;
  requested_approvals_reviewer : string option;
  active_permission_profile : string option;
  permission_profile : string; (* "readOnly" is the built-in *)
}

type turn_context = {
  tc_approval_policy : string;
  tc_approvals_reviewer : string option;
  tc_active_permission_profile : string option;
  tc_permission_profile : string;
}

type history_item =
  | Turn_context_item of turn_context
  | Settings_applied of {
      owner : string option;
      settings : settings_snapshot;
    }
  | Other_history_item

type persisted_resume_settings = {
  prs_approval_policy : string;
  prs_approvals_reviewer : string option;
  prs_active_permission_profile : string option;
  prs_unnamed_permission_profile : string option;
}

let read_only_profile = "readOnly"

let unattributed_read_only_profile ~profile ~active_profile =
  if active_profile = None && profile = read_only_profile then
    Some read_only_profile
  else None

let settings_of_snapshot (s : settings_snapshot) =
  {
    prs_approval_policy = s.approval_policy;
    prs_approvals_reviewer =
      Some
        (Option.value s.requested_approvals_reviewer
           ~default:s.approvals_reviewer);
    prs_active_permission_profile = s.active_permission_profile;
    prs_unnamed_permission_profile =
      (if s.active_permission_profile = None then
         Some s.permission_profile
       else None);
  }

let latest_persisted_resume_settings history =
  let indexed = List.mapi (fun i item -> (i, item)) history in
  let reviewer_before index =
    let earlier =
      List.filter (fun (i, _) -> i < index) indexed |> List.rev
    in
    List.find_map
      (fun (_, item) ->
        match item with
        | Turn_context_item tc -> tc.tc_approvals_reviewer
        | Settings_applied { settings; _ } ->
            Some
              (Option.value settings.requested_approvals_reviewer
                 ~default:settings.approvals_reviewer)
        | Other_history_item -> None)
      earlier
  in
  List.find_map
    (fun (index, item) ->
      match item with
      | Turn_context_item tc ->
          Some
            {
              prs_approval_policy = tc.tc_approval_policy;
              prs_approvals_reviewer =
                (match tc.tc_approvals_reviewer with
                 | Some _ as r -> r
                 | None -> reviewer_before index);
              prs_active_permission_profile =
                tc.tc_active_permission_profile;
              prs_unnamed_permission_profile =
                unattributed_read_only_profile
                  ~profile:tc.tc_permission_profile
                  ~active_profile:tc.tc_active_permission_profile;
            }
      | Settings_applied { owner; settings } ->
          Some
            {
              prs_approval_policy = settings.approval_policy;
              prs_approvals_reviewer =
                Some
                  (Option.value settings.requested_approvals_reviewer
                     ~default:settings.approvals_reviewer);
              prs_active_permission_profile =
                settings.active_permission_profile;
              prs_unnamed_permission_profile =
                (if owner = None then
                   unattributed_read_only_profile
                     ~profile:settings.permission_profile
                     ~active_profile:settings.active_permission_profile
                 else None);
            }
      | Other_history_item -> None)
    (List.rev indexed)

let persisted_resume_settings_from_history history ~thread_id =
  let rec scan latest_legacy = function
    | [] -> latest_persisted_resume_settings history
    | Settings_applied { owner = Some owner; settings } :: _
      when owner = thread_id ->
        Some
          (settings_of_snapshot
             (Option.value latest_legacy ~default:settings))
    | Settings_applied { owner = Some _; _ } :: rest -> scan None rest
    | Settings_applied { owner = None; settings } :: rest ->
        scan
          (match latest_legacy with
           | Some _ -> latest_legacy
           | None -> Some settings)
          rest
    | _ :: rest -> scan latest_legacy rest
  in
  scan None (List.rev history)

(* Model settings: the owner's latest snapshot, or a legacy one
   only while no foreign snapshot has been crossed; non-resumed
   histories have none. *)
let latest_persisted_model_settings ~resumed ~conversation_id history =
  if not resumed then None
  else
    let rec scan crossed_foreign = function
      | [] -> None
      | Settings_applied { owner = Some owner; settings } :: _
        when owner = conversation_id ->
          Some settings
      | Settings_applied { owner = Some _; _ } :: rest -> scan true rest
      | Settings_applied { owner = None; settings } :: rest ->
          if crossed_foreign then scan true rest else Some settings
      | _ :: rest -> scan crossed_foreign rest
    in
    scan false (List.rev history)

(* ---------- thread_read_state.rs ---------- *)
(* Read receipts only for durable, non-ephemeral, non-subagent,
   non-unknown threads whose thread source is absent, user, or the
   agent_created_thread feature.  Attention publishes only on
   terminal visible results; DONT_NOTIFY and active goals suppress
   a clean completion, errors always publish. *)

let read_state_eligible_source = function
  | None -> true
  | Some "user" -> true
  | Some "feature:agent_created_thread" -> true
  | Some _ -> false

let read_state_eligible ~ephemeral ~session_source ~thread_source =
  (not ephemeral)
  && (not (is_non_root_agent_source session_source))
  && session_source <> "unknown"
  && session_source <> "subAgent"
  && read_state_eligible_source thread_source

let read_state_to_api ~first_unread_turn ~revision =
  let first_unread =
    match first_unread_turn with
    | None -> J.Null
    | Some "" -> J.Object [ ("type", J.String "threadStart") ]
    | Some turn_id ->
        J.Object
          [ ("type", J.String "turn"); ("turnId", J.String turn_id) ]
  in
  J.Object
    [ ("firstUnread", first_unread); ("revision", J.String revision) ]

type attention_event =
  | Turn_complete
  | Turn_aborted of { aborted_error : bool }
  | Other_event

(* Returns Some visible, or None when publication must abort
   (DONT_NOTIFY, missing final text on a clean completion, or the
   goal lookup failed). *)
let read_state_attention_visible ~event ~has_error ~final_text
    ~goal_status =
  match event with
  | Turn_complete when has_error -> Some true
  | Turn_complete -> (
      match final_text with
      | None -> None
      | Some text ->
          if contains_substring "<decision>DONT_NOTIFY</decision>" text
          then None
          else
            match goal_status with
            | `Error -> None
            | `Active -> Some false
            | `Other -> Some (trim text <> ""))
  | Turn_aborted { aborted_error } ->
      Some (aborted_error || has_error || final_text <> None)
  | Other_event -> Some false

type read_state_update_outcome =
  | Applied of J.t
  | Conflict of J.t
  | Unavailable

let read_state_update_result = function
  | Applied state -> Ok (J.Object [ ("readState", state) ])
  | Conflict state ->
      let error = E.invalid_request "read state changed" in
      let with_data =
        match error with
        | J.Object fields ->
            J.Object
              (List.map
                 (fun (k, v) ->
                   if k = "data" then
                     ( k,
                       J.Object
                         [
                           ("reason", J.String "readStateConflict");
                           ("readState", state);
                         ] )
                   else (k, v))
                 fields)
        | other -> other
      in
      Error with_data
  | Unavailable ->
      Error (E.invalid_request "thread read state unavailable")

(* Validation order: thread id, db presence (method_not_found),
   eligibility, then the store outcome. *)
let read_state_update_gate ~thread_id_valid ~thread_id_error
    ~db_available ~eligible =
  if not thread_id_valid then
    Error
      (E.invalid_params
         (Printf.sprintf "invalid thread id: %s" thread_id_error))
  else if not db_available then
    Error (E.method_not_found "durable thread read state unavailable")
  else if not eligible then
    Error (E.invalid_request "thread read state unavailable")
  else Ok ()

let read_state_save_error err =
  E.internal_error (Printf.sprintf "read state was not saved: %s" err)

(* ---------- token_usage_replay.rs ---------- *)
(* Replay attribution: the turn active at the latest TokenCount.
   An explicit id still present in the rebuilt thread wins;
   otherwise the active turn position maps into the rebuilt turns.
   With no rebuilt turns only an explicit id (or a compaction-
   checkpoint turn context) is trusted, never a generated id.
   The fallback owner is the latest completed/failed turn, else
   the last turn, else empty. *)

type rollout_item =
  | User_message
  | Agent_message
  | Token_count
  | Turn_started of string option (* explicit id *)
  | Compacted
  | Turn_context_id of string option
  | Other_rollout_item

type replay_turn = { turn_id : string; turn_status : string }

type history_builder = {
  mutable active_id : string option;
  mutable active_explicit : bool;
  mutable active_position : int option;
  mutable active_start_index : int option;
  mutable turn_count : int;
}

let builder_new () =
  {
    active_id = None;
    active_explicit = false;
    active_position = None;
    active_start_index = None;
    turn_count = 0;
  }

let builder_start_turn builder ~index ~explicit_id =
  builder.active_position <- Some builder.turn_count;
  builder.turn_count <- builder.turn_count + 1;
  builder.active_start_index <- Some index;
  match explicit_id with
  | Some id ->
      builder.active_id <- Some id;
      builder.active_explicit <- true
  | None ->
      builder.active_id <-
        Some
          (Printf.sprintf "generated-turn-%d"
             (Option.value builder.active_position ~default:0));
      builder.active_explicit <- false

let builder_handle builder ~index = function
  | User_message -> builder_start_turn builder ~index ~explicit_id:None
  | Turn_started explicit_id ->
      builder_start_turn builder ~index ~explicit_id
  | Agent_message | Token_count | Compacted | Turn_context_id _
  | Other_rollout_item ->
      ()

let latest_token_usage_turn_id turns =
  let rec find_completed = function
    | [] -> None
    | turn :: rest ->
        if turn.turn_status = "completed" || turn.turn_status = "failed"
        then Some turn.turn_id
        else find_completed rest
  in
  match find_completed (List.rev turns) with
  | Some id -> id
  | None -> (
      match List.rev turns with
      | turn :: _ -> turn.turn_id
      | [] -> "")

let latest_token_usage_turn_id_from_rollout items turns =
  let indexed = List.mapi (fun i item -> (i, item)) items in
  let token_count_index =
    List.fold_left
      (fun acc (i, item) ->
        match item with Token_count -> Some i | _ -> acc)
      None indexed
  in
  match token_count_index with
  | None -> None
  | Some tc_index ->
      let builder = builder_new () in
      List.iter
        (fun (i, item) ->
          if i < tc_index then builder_handle builder ~index:i item)
        indexed;
      if turns = [] then
        if builder.active_explicit then builder.active_id
        else
          match builder.active_start_index with
          | None -> None
          | Some start -> (
              let slice =
                List.filter
                  (fun (i, _) -> i >= start && i < tc_index)
                  indexed
                |> List.map snd
              in
              match slice with
              | Compacted :: rest ->
                  List.find_map
                    (function
                      | Turn_context_id id -> id | _ -> None)
                    (List.rev rest)
              | _ -> None)
      else
        match builder.active_id with
        | None -> None
        | Some active_id ->
            if List.exists (fun t -> t.turn_id = active_id) turns then
              Some active_id
            else
              match builder.active_position with
              | Some position -> (
                  match List.nth_opt turns position with
                  | Some turn -> Some turn.turn_id
                  | None -> None)
              | None -> None

let restored_token_usage_turn_id items turns =
  Option.value
    (latest_token_usage_turn_id_from_rollout items turns)
    ~default:(latest_token_usage_turn_id turns)

(* Empty turn id or missing usage info sends nothing; the replay
   is connection-scoped. *)
let token_usage_replay_notification ~thread_id ~turn_id ~token_usage =
  if turn_id = "" then None
  else
    Option.map
      (fun usage ->
        ( "thread/tokenUsage/updated",
          J.Object
            [
              ("threadId", J.String thread_id);
              ("turnId", J.String turn_id);
              ("tokenUsage", usage);
            ] ))
      token_usage

(* ---------- thread_sections.rs ---------- *)
(* threadSection/*: supported-store gate first (method_not_found
   "<op> is unavailable without sqlite state"), then name/id/
   pinned/appearance validation in upstream order; list limit
   defaults to 25 and clamps to 1..=100; appearance icon/color are
   capped at 64 bytes, icon checked first. *)

let thread_list_default_limit = 25
let thread_list_max_limit = 100
let pinned_thread_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
let max_thread_section_appearance_field_bytes = 64

let unsupported_thread_section_operation operation =
  E.method_not_found
    (Printf.sprintf "%s is unavailable without sqlite state" operation)

let thread_section_gate ~supported ~operation =
  if supported then Ok ()
  else Error (unsupported_thread_section_operation operation)

let thread_section_list_limit limit =
  let value = Option.value limit ~default:thread_list_default_limit in
  max 1 (min thread_list_max_limit value)

let validate_thread_section_appearance ~icon ~color =
  let check field = function
    | Some value
      when String.length value > max_thread_section_appearance_field_bytes
      ->
        Some
          (E.invalid_params
             (Printf.sprintf
                "section appearance %s must not exceed %d bytes" field
                max_thread_section_appearance_field_bytes))
    | _ -> None
  in
  match check "icon" icon with
  | Some error -> Error error
  | None -> (
      match check "color" color with
      | Some error -> Error error
      | None -> Ok ())

let thread_section_create_validate ~name ~appearance =
  (* unit round 27: Unicode White_Space trim (Rust str::trim) *)
  let name =
    Codex_appserver_unit_name_trim_value_semantics.trim name
  in
  if name = "" then
    Error (E.invalid_params "section name must not be empty")
  else
    match appearance with
    | None -> Ok name
    | Some (icon, color) -> (
        match validate_thread_section_appearance ~icon ~color with
        | Error e -> Error e
        | Ok () -> Ok name)

(* appearance: None = field absent, Some None = clear,
   Some (Some (icon,color)) = set. *)
let thread_section_update_validate ~name ~section_id ~appearance =
  let name =
    Codex_appserver_unit_name_trim_value_semantics.trim name
  in
  if name = "" then
    Error (E.invalid_params "section name must not be empty")
  else if
    Codex_appserver_unit_name_trim_value_semantics.is_blank section_id
  then
    Error (E.invalid_params "sectionId must not be empty")
  else if section_id = pinned_thread_section_id then
    Error
      (E.invalid_params "the built-in pinned section cannot be renamed")
  else
    match appearance with
    | Some (Some (icon, color)) -> (
        match validate_thread_section_appearance ~icon ~color with
        | Error e -> Error e
        | Ok () -> Ok name)
    | _ -> Ok name

let thread_section_delete_validate ~section_id =
  if
    Codex_appserver_unit_name_trim_value_semantics.is_blank section_id
  then
    Error (E.invalid_params "sectionId must not be empty")
  else if section_id = pinned_thread_section_id then
    Error
      (E.invalid_params "the built-in pinned section cannot be deleted")
  else Ok ()

let thread_section_not_found section_id =
  E.invalid_params
    (Printf.sprintf "thread section not found: %s" section_id)

(* Store error mapping: Unsupported -> unavailable, InvalidRequest
   -> invalid_params verbatim, everything else internal with the
   operation suffix as the action. *)
let thread_section_store_error ~operation ~kind ~message =
  match kind with
  | "unsupported" -> unsupported_thread_section_operation operation
  | "invalidRequest" -> E.invalid_params message
  | _ ->
      let prefix = "threadSection/" in
      let action =
        if
          String.length operation > String.length prefix
          && String.sub operation 0 (String.length prefix) = prefix
        then
          String.sub operation (String.length prefix)
            (String.length operation - String.length prefix)
        else operation
      in
      E.internal_error
        (Printf.sprintf "failed to %s thread section: %s" action message)

let api_thread_section ~id ~name ~appearance =
  J.Object
    [
      ("id", J.String id);
      ("name", J.String name);
      ( "appearance",
        match appearance with
        | None -> J.Null
        | Some (icon, color) ->
            J.Object
              [
                ("icon", J.opt_string icon);
                ("color", J.opt_string color);
              ] );
    ]

(* ---------- initialize_processor.rs ---------- *)
(* initialize: already-initialized and clientInfo.name header
   validation precede any commit; user verification activates only
   for experimental embedded TUI / stdio desktop hosts with device
   support; remote-control ChatGPT mobile clients opt out of MCP
   startup updates; daemon/backend client names never mutate the
   process-global originator or user-agent suffix. *)

let non_originating_client_names = [ "codex_app_server_daemon"; "codex-backend" ]

let is_chatgpt_mobile_client name =
  name = "codex_chatgpt_android_remote"
  || name = "codex_chatgpt_ios_remote"

(* HTTP header value validity (axum HeaderValue::from_str): visible
   ASCII, space and tab, and obs-text are allowed. *)
let valid_header_value s =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <> 127)) then ok := false)
    s;
  !ok

type initialize_inputs = {
  already_initialized : bool;
  client_name : string;
  client_version : string;
  origin : string; (* inProcess | stdio | remoteControl | other *)
  experimental_api : bool;
  device_supported : bool;
  explicit_gateway_oauth : bool;
  required_human_approval : bool;
  opt_out_notification_methods : string list;
}

type initialize_decision = {
  user_verification_enabled : bool;
  mutates_global_identity : bool;
  opt_out_notification_methods : string list;
  user_agent_suffix : string;
  enable_human_approval : bool;
  gateway_login_action : string;
    (* none | allowAutomaticFirst | requireExplicit *)
}

let initialize_decide inputs =
  if inputs.already_initialized then
    Error (E.invalid_request "Already initialized")
  else if not (valid_header_value inputs.client_name) then
    Error
      (E.invalid_request
         (Printf.sprintf
            "Invalid clientInfo.name: '%s'. Must be a valid HTTP header \
             value."
            inputs.client_name))
  else
    let user_verification_enabled =
      inputs.experimental_api
      && ((inputs.origin = "inProcess" && inputs.client_name = "codex-tui")
         || (inputs.origin = "stdio"
            && inputs.client_name = "Codex Desktop"))
      && inputs.device_supported
    in
    let mutates_global_identity =
      not (List.mem inputs.client_name non_originating_client_names)
    in
    let opt_out =
      if
        inputs.origin = "remoteControl"
        && is_chatgpt_mobile_client inputs.client_name
        && not
             (List.mem "mcpServer/startupStatus/updated"
                inputs.opt_out_notification_methods)
      then
        inputs.opt_out_notification_methods
        @ [ "mcpServer/startupStatus/updated" ]
      else inputs.opt_out_notification_methods
    in
    Ok
      {
        user_verification_enabled;
        mutates_global_identity;
        opt_out_notification_methods = opt_out;
        user_agent_suffix =
          Printf.sprintf "%s; %s" inputs.client_name inputs.client_version;
        enable_human_approval =
          inputs.experimental_api && inputs.required_human_approval;
        gateway_login_action =
          (if inputs.explicit_gateway_oauth then "requireExplicit"
           else if mutates_global_identity then "allowAutomaticFirst"
           else "none");
      }

let initialize_response ~user_agent ~codex_home ~platform_family
    ~platform_os =
  J.Object
    [
      ("userAgent", J.String user_agent);
      ("codexHome", J.String codex_home);
      ("platformFamily", J.String platform_family);
      ("platformOs", J.String platform_os);
    ]

let transcribed_modules =
  [
    ("app-server/src/request_processors/rollout.rs", 24);
    ("app-server/src/request_processors/thread_memory.rs", 30);
    ( "app-server/src/request_processors/thread_processor/workspace_switching.rs",
      34 );
    ("app-server/src/request_processors/git_processor.rs", 36);
    ("app-server/src/request_processors/thread_input.rs", 37);
    ("app-server/src/request_processors/memory_status.rs", 59);
    ( "app-server/src/request_processors/thread_processor/resume_permit.rs",
      76 );
    ("app-server/src/request_processors/environment_processor.rs", 101);
    ("app-server/src/request_processors/thread_summary.rs", 101);
    ("app-server/src/request_processors/thread_enrichment.rs", 105);
    ("app-server/src/request_processors/thread_list_state.rs", 125);
    ("app-server/src/request_processors/search.rs", 136);
    ("app-server/src/request_processors/persisted_resume_settings.rs", 159);
    ("app-server/src/request_processors/thread_read_state.rs", 202);
    ("app-server/src/request_processors/token_usage_replay.rs", 221);
    ("app-server/src/request_processors/thread_sections.rs", 237);
    ("app-server/src/request_processors/initialize_processor.rs", 240);
  ]
