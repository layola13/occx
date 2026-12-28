(* Body semantics round 13 (T8): the registered long tail after
   round 12 -- thread_processor start/resume/fork/list/read/archive
   inner bodies, daemon install/update machinery bodies,
   remote-control transport runtime, cloud backend + in-process
   embedder bodies, generated schema bodies, crate golden/suite
   execution semantics, and precision corners.  Transcribed as
   validation orders, decision functions, state machines and
   ordered side-effect plans; nothing here spawns a process or
   thread, opens a socket, dials remote-control/cloud, runs a
   login/dialogue flow, installs a package, or executes a test
   suite (12h hard rule to 2026-12-24 07:36 CST).

   Upstream (openai/codex 52baeae):
   - Thread_body       app-server/src/request_processors/
                       thread_processor.rs (7,333 lines) +
                       thread_lifecycle.rs (1,677)
   - Daemon_machinery  app-server-daemon/src/{managed_install,
                       prepare_install,update_loop,manual_update,
                       migration,release_pruning,install_lock,
                       diagnostics,telemetry,background_command,
                       remote_control_client}.rs +
                       backend/{stderr_log,windows}.rs
   - Remote_runtime    app-server-transport/src/transport/
                       remote_control/{mod,websocket,controller,
                       client_tracker,enroll,server_api,segment,
                       protocol,auth,clients,persistence,
                       desired_state,host_device}.rs +
                       app-server-remote-client/src/{lib,remote,
                       remote_websocket,event_queue,
                       websocket_compression}.rs
   - Cloud_body        app-server-client/src/cloud.rs (1,037) +
                       cloud_backend/{mod,auth,events,idle,parked,
                       preview,realtime,requests,thread_title,
                       visible,account_plugins,cloud_project,
                       model_defaults,realtime_closes}.rs
   - In_process        app-server/src/in_process.rs (1,662) +
                       in_process_{bootstrap,storage}.rs surface
   - Schema_gen        app-server-protocol/src/export.rs (3,142)
                       generation bodies + sdk/typescript/src
                       (2,330) + sdk/python generated/v2_all.py
                       (15,896, datamodel-codegen over the flat
                       v2 bundle) + notification_registry.py (320)
   - Goldens_exec      app-server/tests/{all.rs,common/,suite/}
                       (193 v2 suite files, 1,378 #[tokio::test])
                       + the 6 insta snapshots' execution rules
   - Precision       constants/ordering corners from the above

   Reuse (iron rule, CONTRACT section 6, copy-style only):
   Codex_json/Codex_rpc (ococ lib/json.ml accessor shape, lib/mcp.ml
   + lib/acp.ml JSON-RPC framing ancestry), Codex_transport
   constants + websocket codec shape (ococ lib/websocket.ml),
   Codex_appserver_turn_metadata_mcp_remote_semantics SHA-256 (executable-identity digest shape),
   Codex_appserver_task_topology_root_driver/Codex_appserver_stdio_turn_mcp_feedback_effects registries (rounds 11-12),
   Codex_params/Codex_responses descriptor tables (schema bodies
   derive from them), Codex_feedback_archive ZIP/tar container
   shape (daemon package staging mirrors its no-clobber publish).
   ococ has no thread processor, daemon installer/updater,
   remote-control runtime, cloud backend, in-process embedder,
   schema generator or insta suite, so those bodies are new
   writes over the reused tables.  No dune dependency on the ococ
   main library (occx does not link ocaml_opencode_lib). *)

module J = Codex_json
module R = Codex_rpc
module Transport = Codex_transport

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then true
  else
    let rec go i =
      i + nn <= hn && (String.sub hay i nn = needle || go (i + 1))
    in
    go 0

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* UTF-8 char count: continuation bytes are 10xxxxxx. *)
let char_count s =
  let n = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr n)
    s;
  !n

let clamp lo hi v = max lo (min hi v)

(* escape_default: Rust char::escape_default -- printable ASCII
   passes, everything else becomes \u{...} / \n / \r / \t / \\ /
   \' / ' per byte of the char.  Byte-wise approximation for
   non-ASCII: each UTF-8 byte is escaped as \u{XX} of its byte
   value, which differs from Rust (per-char codepoint); callers
   only use it inside error wording. *)
let escape_default s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\'' -> Buffer.add_string buf "\\'"
      | '"' -> Buffer.add_string buf "\\\""
      | c when Char.code c >= 0x20 && Char.code c < 0x7F ->
          Buffer.add_char buf c
      | c ->
          Buffer.add_string buf
            (Printf.sprintf "\\u{%x}" (Char.code c)))
    s;
  Buffer.contents buf

type rpc_error = { code : int; message : string }

let invalid_request message = { code = R.invalid_request_error_code; message }
let invalid_params message = { code = R.invalid_params_error_code; message }
let internal_error message = { code = R.internal_error_code; message }
let method_not_found message = { code = R.method_not_found_error_code; message }

(* ---------------------------------------------------------------- *)
(* Thread_body: thread_processor.rs inner bodies.                    *)
(* ---------------------------------------------------------------- *)

module Thread_body = struct
  let thread_list_default_limit = 25
  let thread_list_max_limit = 100
  let thread_list_max_filter_ids = 100
  let thread_turns_default_limit = 25
  let thread_turns_max_limit = 100
  let thread_items_default_limit = 25
  let thread_items_max_limit = 100
  let thread_search_occurrences_default_limit = 50
  let thread_search_occurrences_max_limit = 250
  let max_stream_search_term_bytes = 64 * 1024

  let paginated_full_history_deprecation =
    "Full-history hydration is deprecated for paginated threads; use \
     `excludeTurns: true`, then page with `thread/turns/list` and \
     `thread/items/list`."

  let paginated_thread_read_deprecation =
    "Full-history hydration is deprecated for paginated threads; omit \
     `includeTurns` or set it to `false`, then page with \
     `thread/turns/list` and `thread/items/list`."

  (* stage_pending_thread_metadata: empty patch stages nothing and
     reserves no id; Unsupported store maps to method_not_found
     "{operation} is unavailable without sqlite state" (not
     internal), InvalidRequest passes through, anything else is
     internal "failed to stage {operation} metadata: {error}". *)
  type store_error =
    | Store_unsupported of string (* operation *)
    | Store_invalid of string
    | Store_other of string

  let stage_pending_error ~operation = function
    | Store_unsupported _ ->
        method_not_found
          (operation ^ " is unavailable without sqlite state")
    | Store_invalid message -> invalid_request message
    | Store_other error ->
        internal_error
          (Printf.sprintf "failed to stage %s metadata: %s" operation
             error)

  let unsupported_thread_store_operation operation =
    method_not_found
      (operation ^ " is unavailable without sqlite state")

  (* ---- dynamic tools (validate_dynamic_tools, verbatim) ---- *)

  let dynamic_tool_name_max_len = 128
  let dynamic_tool_namespace_max_len = 64
  let dynamic_tool_namespace_description_max_len = 1024
  let dynamic_tool_identifier_pattern = "^[a-zA-Z0-9_-]+$"

  let reserved_responses_namespaces =
    [ "api_tool"; "browser"; "computer"; "container"; "file_search";
      "functions"; "image_gen"; "multi_tool_use"; "python";
      "python_user_visible"; "submodel_delegator"; "terminal";
      "tool_search"; "web" ]

  (* Identifier check order: pattern (byte-wise ASCII alnum/_/-;
     empty string passes the pattern vacuously -- emptiness is
     checked by the caller on the trimmed name first), then char
     length. *)
  let validate_identifier ~label ~max_len value =
    let ok_byte c =
      (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || c = '_' || c = '-'
    in
    let rec all i =
      i >= String.length value || (ok_byte value.[i] && all (i + 1))
    in
    if not (all 0) then
      Error
        (Printf.sprintf
           "%s must match %s to match Responses API: %s" label
           dynamic_tool_identifier_pattern (escape_default value))
    else if char_count value > max_len then
      Error
        (Printf.sprintf
           "%s must be at most %d characters to match Responses API: %s"
           label max_len (escape_default value))
    else Ok ()

  type dynamic_tool = {
    dt_name : string;
    dt_defer_loading : bool;
    dt_schema_ok : bool; (* parse_tool_input_schema outcome *)
    dt_schema_error : string;
  }

  type dynamic_spec =
    | Dyn_function of dynamic_tool
    | Dyn_namespace of {
        ns_name : string;
        ns_description : string;
        ns_tools : dynamic_tool list;
      }

  (* Per-tool order: trim-empty, whitespace, identifier, reserved
     mcp/mcp__ prefix, duplicate (namespace-scoped seen set for
     namespace tools, global for top-level), defer-loading needs
     namespace, input-schema parse. *)
  let validate_dynamic_tool ~namespace ~seen tool =
    let name = trim tool.dt_name in
    if name = "" then Error "dynamic tool name must not be empty"
    else if name <> tool.dt_name then
      Error
        (Printf.sprintf "dynamic tool name has leading/trailing \
                         whitespace: %s"
           (escape_default tool.dt_name))
    else
      match
        validate_identifier ~label:"dynamic tool name"
          ~max_len:dynamic_tool_name_max_len name
      with
      | Error e -> Error e
      | Ok () ->
          if name = "mcp" || starts_with "mcp__" name then
            Error ("dynamic tool name is reserved: " ^ name)
          else if List.mem name seen then
            Error
              (match namespace with
               | Some ns ->
                   Printf.sprintf
                     "duplicate dynamic tool name in namespace %s: %s"
                     ns name
               | None -> "duplicate dynamic tool name: " ^ name)
          else if tool.dt_defer_loading && namespace = None then
            Error
              ("deferred dynamic tool must include a namespace: " ^ name)
          else if not tool.dt_schema_ok then
            Error
              (Printf.sprintf
                 "dynamic tool input schema is not supported for %s: %s"
                 name tool.dt_schema_error)
          else Ok name

  (* Namespace order: trim-empty, whitespace, identifier,
     description char cap, mcp reserved, Responses reserved,
     duplicate namespace, non-empty tools, then each tool with a
     fresh namespace-local seen set.  Specs are validated in
     declaration order; first error wins. *)
  let validate_dynamic_tools specs =
    let rec go seen_tools seen_ns = function
      | [] -> Ok ()
      | Dyn_function tool :: rest -> (
          match
            validate_dynamic_tool ~namespace:None ~seen:seen_tools tool
          with
          | Error e -> Error e
          | Ok name -> go (name :: seen_tools) seen_ns rest)
      | Dyn_namespace ns :: rest -> (
          let name = trim ns.ns_name in
          if name = "" then
            Error "dynamic tool namespace must not be empty"
          else if name <> ns.ns_name then
            Error
              (Printf.sprintf
                 "dynamic tool namespace has leading/trailing \
                  whitespace: %s"
                 (escape_default ns.ns_name))
          else
            match
              validate_identifier ~label:"dynamic tool namespace"
                ~max_len:dynamic_tool_namespace_max_len name
            with
            | Error e -> Error e
            | Ok () ->
                if
                  char_count ns.ns_description
                  > dynamic_tool_namespace_description_max_len
                then
                  Error
                    (Printf.sprintf
                       "dynamic tool namespace description must be at \
                        most %d characters"
                       dynamic_tool_namespace_description_max_len)
                else if name = "mcp" || starts_with "mcp__" name then
                  Error ("dynamic tool namespace is reserved: " ^ name)
                else if List.mem name reserved_responses_namespaces then
                  Error
                    (Printf.sprintf
                       "dynamic tool namespace collides with a reserved \
                        Responses API namespace: %s"
                       name)
                else if List.mem name seen_ns then
                  Error ("duplicate dynamic tool namespace: " ^ name)
                else if ns.ns_tools = [] then
                  Error
                    (Printf.sprintf
                       "dynamic tool namespace must contain at least \
                        one tool: %s"
                       name)
                else
                  let rec tools seen = function
                    | [] -> Ok ()
                    | t :: ts -> (
                        match
                          validate_dynamic_tool
                            ~namespace:(Some name) ~seen t
                        with
                        | Error e -> Error e
                        | Ok n -> tools (n :: seen) ts)
                  in
                  match tools [] ns.ns_tools with
                  | Error e -> Error e
                  | Ok () -> go seen_tools (name :: seen_ns) rest)
    in
    go [] [] specs

  (* Callable-function count: namespace containers count their
     tools, top-level functions count 1. *)
  let dynamic_tool_count specs =
    List.fold_left
      (fun acc -> function
        | Dyn_function _ -> acc + 1
        | Dyn_namespace ns -> acc + List.length ns.ns_tools)
      0 specs

  (* ---- thread/start inner validation order ---- *)

  type start_params = {
    isolated_dynamic_tools : bool;
    has_base_instructions : bool;
    has_developer_instructions : bool;
    history_mode_paginated : bool;
    store_supports_paginated : bool;
    has_sandbox : bool;
    has_permissions : bool;
    project_id : string option;
    project_exists : bool;
    runtime_roots_error : string option;
    environment_error : rpc_error option;
  }

  (* Order in thread_start_inner, before the background task is
     spawned: isolated-instructions, paginated-support,
     sandbox+permissions conflict, projectId empty/exists,
     runtimeWorkspaceRoots native conversion, environment
     resolution.  Spawn failure of the background task itself is
     internal "thread startup task stopped before completing";
     errors inside the task are sent as the request error, the
     handler itself returns Ok once spawned. *)
  let thread_start_validate p =
    if
      p.isolated_dynamic_tools
      && not (p.has_base_instructions && p.has_developer_instructions)
    then
      Error
        (invalid_request
           "isolated dynamic tools require explicit baseInstructions \
            and developerInstructions")
    else if p.history_mode_paginated && not p.store_supports_paginated
    then
      Error
        (invalid_request
           "paginated threads require thread/turns/list and \
            thread/items/list support")
    else if p.has_sandbox && p.has_permissions then
      Error
        (invalid_request "`permissions` cannot be combined with `sandbox`")
    else
      match p.project_id with
      | Some "" -> Error (invalid_request "projectId must not be empty")
      | Some id when not p.project_exists ->
          Error (invalid_request ("project not found: " ^ id))
      | _ -> (
          match p.runtime_roots_error with
          | Some err ->
              Error
                (invalid_request ("invalid runtimeWorkspaceRoots: " ^ err))
          | None -> (
              match p.environment_error with
              | Some e -> Error e
              | None -> Ok ()))

  let thread_start_spawn_failure =
    internal_error "thread startup task stopped before completing"

  (* reviewer_workspace_roots: single implicit environment inherits
     its roots; multiple explicit environments -> empty; no explicit
     environments -> empty iff default environment count != 1. *)
  type reviewer_roots =
    | Reviewer_inherit of string list
    | Reviewer_empty
    | Reviewer_default

  let reviewer_workspace_roots ~environment_requests
      ~default_environment_count =
    match environment_requests with
    | Some [ only ] -> Reviewer_inherit only
    | Some _ -> Reviewer_empty
    | None ->
        if default_environment_count <> 1 then Reviewer_empty
        else Reviewer_default

  (* thread_start_task ordered plan. *)
  let thread_start_task_plan =
    [ "load_with_overrides (config_overrides, typesafe_overrides); \
       failure -> config_load_error";
      "ephemeral && daybreakEnabled.is_some -> invalid_request \
       \"daybreakEnabled is not supported for ephemeral threads\"";
      "effective permission profile: Disabled|External trust the \
       project; Managed trusts iff fs policy can write cwd";
      "implicit trust gate: no explicit instructions && requested \
       cwd && no trust level && not projectless && permissions \
       trust -> disable_implicit_project_trust ? invalid_request \
       \"thread start would implicitly trust the project\" : persist \
       Trusted at git root (fallback cwd); persist failure warns \
       and reloads with in-memory projects.trust_level=trusted CLI \
       override appended";
      "config warnings: startup_warnings + execpolicy warning, \
       deduped against initial_config_warnings, sent only to the \
       requesting connection";
      "environment_requests default from manager (cwd, workspace \
       roots); dynamic_tools validated iff non-empty; count \
       callable functions for the span";
      "history_mode default: Paginated iff !ephemeral && store \
       supports paginated lists";
      "explicit isolation inserts ToolPolicy{dynamic_tools_only}; \
       experimental_raw_events inserts UsageAttributionPolicy::\
       Retain; selected capability roots inserted iff non-empty";
      "non-ephemeral: stage pending metadata (project_id, \
       daybreak_enabled) reserving the thread id; ephemeral \
       reserves a fresh id without staging";
      "register creating connection on the thread BEFORE \
       start_thread (prewarm attestation can call back)";
      "start_thread: InitialHistory New|Cleared by \
       session_start_source (default Startup), parent trace, \
       metrics service name; error -> remove thread state + \
       remove pending metadata, InvalidRequest->invalid_request, \
       UnsupportedOperation->method_not_found, else internal \
       \"error creating thread: {err}\"";
      "record startup phase thread_start_create_thread=ready; \
       set_app_server_client_info (failure internal \"failed to set \
       app server client info: {err}\")";
      "build thread from loaded snapshot; stamp project_id + \
       daybreak_enabled from params (not snapshot)";
      "auto-attach conversation listener (result only logged); \
       upsert watch silently; resolve status with \
       has_in_progress_turn=false";
      "send ThreadStartResponse (multi_agent_mode always \
       ExplicitRequestOnly) with thread originator, THEN broadcast \
       thread/started notification; record thread_start_total" ]

  (* build_thread_config_overrides field mapping: permissions ->
     default_permissions, runtime roots -> workspace_roots,
     sandbox/approval/reviewer via to_core, linux sandbox exe from
     arg0 paths, rest Default. *)
  let build_overrides_fields =
    [ ("model", "model"); ("model_provider", "model_provider");
      ("service_tier", "service_tier (double option preserved)");
      ("cwd", "cwd as PathBuf");
      ("runtime_workspace_roots", "workspace_roots");
      ("permissions", "default_permissions");
      ("approval_policy", "approval_policy.to_core");
      ("approvals_reviewer", "approvals_reviewer.to_core");
      ("sandbox", "sandbox_mode.to_core");
      ("arg0 codex_linux_sandbox_exe", "codex_linux_sandbox_exe");
      ("base_instructions", "base_instructions");
      ("developer_instructions", "developer_instructions");
      ("personality", "personality") ]

  (* Shutdown bounds: drain_background_tasks closes the tracker and
     waits 10s (warn + proceed on timeout);
     clear_all_thread_listeners drops registrations + skills
     watcher on a blocking worker (macOS watch stop can block);
     shutdown_threads bounded 10s, per-thread warn lines. *)
  let drain_background_tasks_timeout_secs = 10
  let shutdown_threads_bound_secs = 10

  let shutdown_warn_submit_failed thread_id =
    "failed to submit Shutdown to thread " ^ thread_id

  let shutdown_warn_timed_out thread_id =
    "timed out waiting for thread " ^ thread_id ^ " to shut down"
end

module Thread_resume = struct
  (* thread_resume_inner control flow: ControlFlow::Break = done,
     Continue = retry the whole inner (permit upgrade or prepared
     config recheck).  Exclusive permit iff retry.force_exclusive
     or DaemonRecovery target. *)
  type resume_target = Client | Daemon_recovery of bool (* saved turn *)

  type running_result =
    | Handled (* delegated; completion oneshot awaited *)
    | Not_running of bool (* stored thread probe present *)
    | Needs_exclusive

  type resume_step =
    | Break_done
    | Continue_retry
    | Fail of rpc_error

  let thread_closing_for_resume thread_id =
    invalid_request
      (Printf.sprintf "thread %s is closing; retry thread/resume after the thread is closed" thread_id)

  let exclusive_permit ~force_exclusive = function
    | Daemon_recovery _ -> true
    | Client -> force_exclusive

  let resume_prechecks ~pending_unload ~has_sandbox ~has_permissions
      ~thread_id =
    if pending_unload then
      Fail (thread_closing_for_resume thread_id)
    else if has_sandbox && has_permissions then
      Fail
        (invalid_request
           "`permissions` cannot be combined with `sandbox`")
    else Break_done (* proceed *)

  let resume_plan =
    [ "pending unload contains thread_id -> thread_closing_for_resume \
       (checked before sandbox/permissions conflict)";
      "sandbox+permissions conflict; redact flag from client name \
       (should_redact_thread_resume_payloads)";
      "acquire ResumePermit (exclusive for daemon recovery / forced \
       retry, else shared); held permit from a previous Continue \
       is reused";
      "Client: resume_running_thread probe -- Handled: drop permit, \
       await completion, closed completion -> \
       thread_closing_for_resume, Break; NotRunning(stored): reuse \
       probe, skip re-read; NeedsExclusive: upgrade permit, \
       Continue";
      "DaemonRecovery: parse id (invalid thread id: {err}); already \
       loaded -> continue_daemon_turn if saved, Break; else cold";
      "history param: resume_thread_from_history, no source thread; \
       else read stored (probe or read_stored_thread_for_resume \
       include_history=false), permit.check_id, shared-permit \
       source_can_share recheck (upgrade+Continue), resume-account \
       check, load initial history, check_id + share recheck again";
      "resumed id check_id; shared permit + session source kind \
       cannot share -> upgrade+Continue";
      "goal-resume guard: lock_goal_resume, wait pending shutdown \
       drain; pending unload recheck under guard";
      "paginated + include_turns + no prepared config + Client -> \
       deprecation notice (full-history summary) to that connection";
      "parent-owned V2 child (cannot accept direct input): \
       DaemonRecovery -> Break silently; Client -> \
       ensure_multi_agent_v2_child_loaded, failure invalid_request \
       \"cannot resume an unloaded multi-agent v2 sub-agent through \
       its parent; resume the parent first, or use thread/read to \
       inspect it\"; attach with only excludeTurns/initialTurnsPage \
       preserved, all other params defaulted";
      "permit.finish_probe; history cwd from owned settings \
       snapshot else session cwd";
      "runtime roots restore: explicit roots win; else owned \
       snapshot roots (authoritative, missing roots do not \
       resurrect older) else session-meta roots iff meta id == \
       conversation id; retarget saved_cwd -> resume cwd, dedupe, \
       validate each root (invalid_params \"cannot restore \
       workspace root `{}` on this host: {err}. Pass \
       `runtimeWorkspaceRoots` with valid local paths or an empty \
       list.\")";
      "typesafe overrides; approval_policy lifted out of raw config \
       overrides iff typesafe absent (invalid_params \"invalid \
       `approval_policy` config override: {err}\")";
      "persisted settings restore gates: service_tier iff typesafe \
       none && no raw override; summary iff no raw override; \
       personality iff typesafe none && no raw override; reasoning \
       effort cleared iff no explicit model override && persisted \
       metadata has none";
      "load_and_apply_persisted_resume_metadata: approval/reviewer/ \
       permission profile from persisted settings, then state-db \
       metadata merge (absent db/thread -> None, errors swallowed \
       via .ok().flatten())";
      "prepared-config cache: hit iff state (history_cwd, roots, \
       persisted metadata/settings) equal; miss drops goal guard + \
       permit during load_for_resume (host callback), stores \
       prepared (paginated resumed history kept as model context), \
       Continue to recheck archive/delete/alias";
      "start_thread with history; DaemonRecovery success: upsert \
       watch, emit idle lifecycle Completed, continue_daemon_turn, \
       ensure listener task, Break (no response)";
      "Client success: set client info, rollout_path required \
       (internal \"rollout path missing for thread {id}\"), \
       paginated persist_thread(Standard), materialize full turns \
       iff paginated+include, attach listener, load thread view, \
       stamp thread_source from snapshot, upsert watch, status + \
       interrupt stale turns (has_live_in_progress_turn=false)";
      "history head cursors iff snapshot paginated else default; \
       initial_turns_page via paginated page or rollout-items \
       builder; token-usage turn id iff (include||paginated) && \
       non-empty && (!paginated || not forked)";
      "redact turns + initial page payloads iff redact flag; send \
       response with originator, then token-usage update to the \
       connection, goal snapshot, idle lifecycle";
      "start_thread error: InvalidRequest -> invalid_request, else \
       internal \"error resuming thread: {err}\" (no \
       UnsupportedOperation arm, unlike start)" ]

  (* resume_running_thread decisions. *)
  let running_resume_plan =
    [ "history param + already running -> invalid_request \"cannot \
       resume thread {id} with history while it is already running\"";
      "probe order: by id first; miss -> read stored by id/path, \
       then get_thread by stored id; still miss -> NotRunning with \
       the stored probe boxed for reuse";
      "resume-account check before isolation check; explicit \
       isolation -> invalid_request \"cannot resume an explicitly \
       isolated thread\"";
      "stale path: requested vs active (live rollout path preferred \
       over stored) compared after normalization -> invalid_request \
       \"cannot resume running thread {id} with stale path: \
       requested `{}`, active `{}`\"";
      "permit.check_id; shared permit + source/kind cannot share -> \
       NeedsExclusive (no error)";
      "override mismatches collected against resume config snapshot \
       + selected service tier; non-empty + subscribers/status \
       decides reject-vs-attach (collect_resume_override_mismatches)" ]

  (* Persisted-settings merge helpers (top of file). *)
  let merge_plan =
    [ "collect_resume_override_mismatches: model/provider/tier/cwd/ \
       roots/approval/reviewer/sandbox/permissions/personality/ \
       instructions compared only when the param is set";
      "merge_persisted_resume_metadata: persisted model/provider/ \
       effort fill only unset typesafe/raw slots";
      "normalize_thread_list_cwd_filters: string-or-list, empty \
       entries dropped, relative resolved against server cwd";
      "has_model_resume_override: typesafe model/provider or raw \
       model/model_provider keys; has_permission_override: \
       permissions/sandbox typesafe or raw default_permissions/ \
       sandbox_mode keys";
      "apply_persisted_permission_profile: only when no explicit \
       permission override in either layer" ]
end

module Thread_fork_list = struct
  (* thread_fork_inner validation order (first error wins). *)
  type fork_params = {
    experimental_disable_prediction_mcp : bool;
    experimental_prediction_mode : bool;
    has_config_overrides : bool;
    ephemeral : bool;
    attach_to_source : bool;
    defer_goal_continuation : bool;
    has_state_db : bool;
    is_local_store : bool;
    has_sandbox : bool;
    has_permissions : bool;
    paginated_source : bool;
    include_turns : bool;
    last_turn_id : bool;
    before_turn_id : bool;
  }

  let fork_validate p =
    if
      p.experimental_disable_prediction_mcp
      && not p.experimental_prediction_mode
    then
      Error
        (invalid_request
           "`experimentalDisablePredictionMcp` requires `experimentalPredictionMode: true`")
    else if p.experimental_prediction_mode && p.has_config_overrides
    then
      Error
        (invalid_request
           "`experimentalPredictionMode` cannot be combined with configuration overrides")
    else if p.experimental_prediction_mode && not p.ephemeral then
      Error
        (invalid_request "`experimentalPredictionMode` requires `ephemeral: true`")
    else if p.attach_to_source && (p.ephemeral || p.defer_goal_continuation)
    then
      Error
        (invalid_request
           "attachToSource cannot be combined with ephemeral or deferGoalContinuation")
    else if
      p.attach_to_source && (not p.has_state_db || not p.is_local_store)
    then
      Error
        (Thread_body.unsupported_thread_store_operation "attached threads")
    else if p.has_sandbox && p.has_permissions then
      Error
        (invalid_request "`permissions` cannot be combined with `sandbox`")
    else if p.attach_to_source && not p.paginated_source then
      Error
        (invalid_request "attachToSource requires a paginated parent")
    else if p.last_turn_id && p.before_turn_id then
      Error
        (invalid_request
           "`beforeTurnId` cannot be combined with `lastTurnId`")
    else if p.ephemeral && p.defer_goal_continuation then
      Error
        (invalid_request
           "`deferGoalContinuation` cannot be combined with `ephemeral`")
    else if p.paginated_source && p.ephemeral && p.include_turns then
      Error
        (invalid_request
           "ephemeral paginated thread/fork requires `excludeTurns: true`")
    else Ok ()

  let fork_plan =
    [ "prediction fork: fork_options_from_parent boxed off-stack; \
       InvalidRequest -> \"`experimentalPredictionMode` requires a \
       loaded parent\", else internal \"failed to inherit parent \
       state: {err}\"";
      "thread_unload_delay_secs cli override: non-u64 -> \
       invalid_request \"`thread_unload_delay_secs` must be a \
       non-negative integer\"; Instant overflow -> \"... is too large\"";
      "paginated source: prepare_fork boundary (last/before/neither); \
       InvalidRequest passes, NotFound -> invalid_request \"no \
       rollout found for thread id {id}\", Unsupported -> \
       method_not_found \"paginated_threads is not supported yet\", \
       else internal \"failed to prepare paginated fork: {err}\"";
      "non-paginated: source history must be persisted (internal \
       \"thread {id} did not include persisted history\")";
      "windows non-prediction: windows_sandbox_mode cli override \
       injected from config/level when set";
      "latest settings: loaded parent snapshot preferred, else \
       load_latest_fork_settings; approval/reviewer/permission \
       restored only into unset slots; multi-agent version read \
       from source history before truncation, stamped into fork \
       session-meta only (source rollout unchanged)";
      "truncate history at boundary (core_thread_write_error \
       \"truncate thread for fork\"); preview inherited / \
       pre-compaction / none for paginated-or-ephemeral";
      "goal snapshot inherited (thread_fork_goal) unless deferred; \
       ephemeral turns/token-usage computed only when include_turns" ]

  (* thread/list + thread/search. *)
  let list_page_size limit =
    clamp 1 Thread_body.thread_list_max_limit
      (Option.value limit ~default:Thread_body.thread_list_default_limit)

  let list_plan =
    [ "originator filter -> invalid_params \"originator filtering is \
       not supported by the local app-server\" (checked first)";
      "projectId empty -> invalid_params \"projectId must not be \
       empty\"; unknown -> invalid_params \"project not found: {id}\" \
       (note: invalid_params here, invalid_request in start)";
      "cwd filters normalized; includeAttachedThreads without \
       non-empty searchTerm -> invalid_request \"includeAttachedThreads \
       requires a non-empty searchTerm\"";
      "relation filter: at most one of parent/ancestor/attached; \
       each id parsed with its own wording (invalid parent thread \
       id / invalid ancestor thread id / invalid attached thread \
       parent id)";
      "page size clamp(1,100) of limit-or-25 (limit 0 clamps to 1, \
       not an error); sort_key default CreatedAt; direction default \
       depends on sort key";
      "archived default false; backwards_cursor from first row + \
       sort key/direction; next_cursor from store";
      "search: term trimmed, empty -> invalid_request \"thread/search \
       requires a non-empty searchTerm\"; streaming term > 64KiB -> \
       invalid_params \"thread/search/stream searchTerm exceeds \
       65536 UTF-8 bytes\"; sort default CreatedAt/Desc; source \
       kinds post-filtered (compute_source_filters); provisional \
       rows streamed before final page; cancellation -> \
       invalid_request \"thread search cancelled\"";
      "loaded list: live threads only, enriched; read: live view \
       preferred, stored fallback, paginated includeTurns -> \
       deprecation notice; turns/items pages clamp(1,100) default \
       25, occurrences clamp(1,250) default 50" ]

  (* Archive/unarchive: descendants included, order reversed after
     the root (deepest first), prepare (persist + unload) before
     store mutation, already-archived excluded; empty set is Ok
     with no notification.  Unarchive restores the subtree and
     returns the root thread. *)
  let archive_order root descendants =
    root :: List.rev descendants

  let archive_plan =
    [ "parse session id (invalid session id: {err}); persist loaded \
       thread (Standard) before lookup";
      "collect root + descendants with archived_at none \
       (include_archived=false for root probe, true for subtree)";
      "empty -> Ok, no store call, no notification";
      "prepare_thread_for_archive each (root first, then \
       descendants in collected order); archive_threads in \
       root::reverse(descendants) order; mutation error -> \
       thread_store_mutation_error(\"archive\")";
      "thread/archived notification per archived id after response; \
       unarchive mirrors with \"unarchive\" and returns thread" ]

  (* Cursor codecs: turns cursor is opaque serialized
     (turn_id, direction) -- parse failure is invalid_params;
     backwards cursor derived from sort key value of first row. *)
  let turns_page_size limit =
    clamp 1 Thread_body.thread_turns_max_limit
      (Option.value limit ~default:Thread_body.thread_turns_default_limit)

  let items_page_size limit =
    clamp 1 Thread_body.thread_items_max_limit
      (Option.value limit ~default:Thread_body.thread_items_default_limit)

  let occurrences_page_size limit =
    clamp 1 Thread_body.thread_search_occurrences_max_limit
      (Option.value limit
         ~default:Thread_body.thread_search_occurrences_default_limit)

  (* Deferral: MCP tool-call results with large output defer to
     thread/items/read; image reads go through a worker
     (internal 'image reference worker failed' / 'image read \
     worker failed', unavailable -> invalid_request 'image is \
     unavailable'). *)
  let image_unavailable = invalid_request "image is unavailable"
end

(* ---------------------------------------------------------------- *)
(* Daemon_machinery: install/update bodies behind round-9 plans.     *)
(* ---------------------------------------------------------------- *)

module Daemon_machinery = struct
  (* managed_install::package_root decision.  Presence = symlink_
     metadata not NotFound (dangling links count).  Dedicated wins
     if its current or either new pid file exists; standalone only
     via legacy pid files, or standalone current + no new stderr
     logs + a legacy stderr log; default dedicated. *)
  type package_presence = {
    dedicated_current : bool;
    daemon_pid : bool;
    daemon_update_pid : bool;
    legacy_pid : bool;
    legacy_update_pid : bool;
    standalone_current : bool;
    daemon_stderr_log : bool;
    daemon_updater_stderr_log : bool;
    legacy_stderr_log : bool;
    legacy_updater_stderr_log : bool;
  }

  type package_root_kind = Dedicated | Standalone

  let package_root p =
    if p.dedicated_current || p.daemon_pid || p.daemon_update_pid then
      Dedicated
    else if
      p.legacy_pid || p.legacy_update_pid
      || (p.standalone_current
          && not p.daemon_stderr_log
          && not p.daemon_updater_stderr_log
          && (p.legacy_stderr_log || p.legacy_updater_stderr_log))
    then Standalone
    else Dedicated

  let package_root_path ~codex_home = function
    | Dedicated -> codex_home ^ "/packages/app-server-daemon"
    | Standalone -> codex_home ^ "/packages/standalone"

  (* managed_codex_bin: packaged current/bin/codex[.exe] wins if it
     is a file, or legacy current/codex is not a file and (windows
     or dedicated root); else legacy path. *)
  let managed_codex_bin_choice ~packaged_is_file ~legacy_is_file
      ~windows ~root =
    if
      packaged_is_file
      || ((not legacy_is_file) && (windows || root = Dedicated))
    then `Packaged
    else `Legacy

  let release_targets =
    [ "aarch64-apple-darwin"; "x86_64-apple-darwin";
      "aarch64-unknown-linux-gnu"; "x86_64-unknown-linux-gnu";
      "aarch64-unknown-linux-musl"; "x86_64-unknown-linux-musl";
      "aarch64-pc-windows-msvc"; "x86_64-pc-windows-msvc" ]

  (* is_stable_standalone_release: current canonicalizes inside
     releases/, name is {x.y.z}-{target} with numeric components,
     auto-update-version file content equals the release name
     exactly (no trim), binary canonicalizes inside the release;
     standalone *-gnu names are excluded (GNU packages seed the
     dedicated dir but keep legacy updater eligibility). *)
  let stable_release_version ~root ~release_name =
    if root = Standalone && ends_with "-gnu" release_name then None
    else
      let rec find = function
        | [] -> None
        | target :: rest ->
            let suffix = "-" ^ target in
            if ends_with suffix release_name then
              Some
                (String.sub release_name 0
                   (String.length release_name - String.length suffix))
            else find rest
      in
      match find release_targets with
      | None -> None
      | Some version ->
          let parts = String.split_on_char '.' version in
          let numeric s =
            s <> ""
            && String.for_all (fun c -> c >= '0' && c <= '9') s
          in
          if List.length parts = 3 && List.for_all numeric parts then
            Some version
          else None

  (* supports_daemon_command probe: `codex app-server daemon
     <args>` (pid-update-loop --help for the update loop), null
     stdio, kill_on_drop, 5s timeout, success status only;
     windows CREATE_NO_WINDOW. *)
  let probe_timeout_secs = 5
  let probe_args = [ "app-server"; "daemon"; "pid-update-loop"; "--help" ]

  (* managed_codex_version: `--version`, non-zero -> "managed Codex
     binary {path} exited with status {status}", non-utf8 ->
     "managed Codex version was not utf-8: {path}", parse failure
     from parse_codex_version. *)
  let version_error_exit ~path ~status =
    Printf.sprintf "managed Codex binary %s exited with status %s" path
      status

  (* ExecutableIdentity: sha256 digest (streamed, spawn_blocking;
     macos/aarch64 parallel hash buffer 8MiB) + optional
     path_digest distinguishing identical-byte generations;
     same_contents compares digest only. *)
  let parallel_hash_buffer_bytes = 8 * 1024 * 1024

  type executable_identity = {
    digest : string; (* 32 bytes *)
    path_digest : string option;
  }

  let same_contents a b = a.digest = b.digest
  let same_generation a b = a = b

  (* prepare_install::prepare_from_package ordered plan. *)
  let prepare_plan =
    [ "home = settings_file grandparent (else \"daemon settings path \
       has no Codex home\"); previous_root vs dedicated root; \
       managed bin must start with previous_root (\"daemon package \
       location changed; retry the command\")";
      "Missing mode short-circuits Ok(true): previous root is \
       standalone, a backend is running, probe succeeds, or \
       current already exists (then ensure_managed_codex_bin)";
      "create dedicated root; recheck package_root unchanged; \
       running-but-unmanaged -> \"app server is running but is not \
       managed by codex app-server daemon\"";
      "snapshot selection (canonical release + raw link target + \
       installed flag) for change detection across confirmation";
      "not installed: backend must be none (\"stop the daemon with \
       `codex app-server daemon stop` before repairing its \
       package\"); dangling non-link current in dedicated root -> \
       \"cannot replace {}; move the incomplete selection aside \
       before retrying\"";
      "Missing requires no previous link and not installed \
       (\"daemon selection changed; retry the command\")";
      "source package required (\"this CLI has no complete local \
       package; install a packaged Codex CLI or use the standalone \
       installer\"); CODEX_HOME outside source package";
      "manifest codex-package.json: version, target == platform \
       target, entrypoint bin/codex[.exe] or WinGet layoutVersion 1 \
       codex-{target}.exe (\"the CLI package does not match this \
       platform or executable\"); validate_package(source)";
      "running exe identity taken before confirmation (local build \
       may swap); Replace confirms InstallRequest{source, version, \
       destination, installed_version (5s probe, errors -> None), \
       restart_required}; decline -> Ok(false), nothing changed";
      "Missing prints diagnostic \"Installing daemon from CLI \
       version {version} into {}...\" and does not confirm";
      "Replace takes operation lock after confirmation (confirmation \
       must not block lifecycle), rechecks update policy + reloads \
       settings; install lock on root; selection/backend rechecks";
      "stage into .staging.* tempdir inside root: package_tree \
       hashes + copies same bytes, relative file links materialized, \
       escaping/dir links rejected, unsupported file -> \"package \
       contains an unsupported file\", permissions preserved";
      "macOS CodexCLI.app staged exe; WinGet voice manifest \
       checksums verified (\"invalid WinGet voice manifest \
       checksums\" / \"WinGet voice manifest is missing the CLI \
       checksum\"); validate_package(stage); stable version must \
       equal binary --version";
      "release name: stable+Missing -> {version}-{target}, else \
       local-{digest}-{target} (alternate digest name if the pinned \
       copy lost its exe); rename stage -> releases/{name} \
       (no-clobber), unix compat symlink codex -> bin/codex";
      "publish current via temp symlink + rename over current \
       (atomic); windows validate_selection; restart managed \
       backend iff one was running; release_pruning::prune \
       best-effort (error only logged)";
      "update_from_cli: ensure platform, windows not-elevated, \
       update policy, Replace; success message \"The CLI package is \
       selected and pinned. Run `codex app-server daemon update` to \
       return to production updates.\" with installed + running \
       (probe, errors -> None) versions" ]

  (* validate_package / platform_target. *)
  let platform_target ~os ~arch ~env =
    match (os, arch, env) with
    | "macos", "aarch64", _ -> Ok "aarch64-apple-darwin"
    | "macos", "x86_64", _ -> Ok "x86_64-apple-darwin"
    | "linux", "aarch64", "gnu" -> Ok "aarch64-unknown-linux-gnu"
    | "linux", "x86_64", "gnu" -> Ok "x86_64-unknown-linux-gnu"
    | "linux", "aarch64", "musl" -> Ok "aarch64-unknown-linux-musl"
    | "linux", "x86_64", "musl" -> Ok "x86_64-unknown-linux-musl"
    | "windows", "aarch64", _ -> Ok "aarch64-pc-windows-msvc"
    | "windows", "x86_64", _ -> Ok "x86_64-pc-windows-msvc"
    | _ ->
        Error
          (Printf.sprintf "unsupported packaged daemon platform %s/%s" os
             arch)

  (* stable_version: semver parse with no prerelease/build. *)
  let stable_version v =
    match String.split_on_char '.' v with
    | [ a; b; c ] ->
        let num s =
          s <> ""
          && String.for_all (fun ch -> ch >= '0' && ch <= '9') s
          && (String.length s = 1 || s.[0] <> '0')
        in
        if num a && num b && num c then Some v else None
    | _ -> None

  (* update_loop constants + decisions. *)
  let check_request = "check?\n"
  let initial_update_delay_secs = 5 * 60
  let restart_retry_interval_ms = 50
  let installer_stderr_tail_bytes = 2 * 1024
  let installer_stderr_drain_timeout_secs = 1
  let install_url_unix = "https://chatgpt.com/codex/install.sh"
  let install_url_windows = "https://chatgpt.com/codex/install.ps1"
  let background_check_deadline_secs = 30
  let manual_response_max_bytes = 16 * 1024

  (* CliUpdate::allowed reason order: not stable standalone and not
     managed release -> silently false (no diagnostic); pinned/
     outside stable, auto-update disabled, managed policy -- each
     with diagnostic "Skipping the background server update because
     {reason}."  pending(): NotFound daemon -> None, other error
     propagates; windows elevated -> eprintln skip + None. *)
  type update_gate =
    | Gate_allowed
    | Gate_silent
    | Gate_skip of string

  let cli_update_gate ~stable_standalone ~managed_release
      ~auto_update_enabled ~policy_allowed =
    if not stable_standalone then
      if not managed_release then Gate_silent
      else
        Gate_skip "the installed version is pinned or outside the stable channel"
    else if not auto_update_enabled then
      Gate_skip "automatic updates are disabled"
    else if not policy_allowed then
      Gate_skip "managed policy disables updates"
    else Gate_allowed

  let update_loop_plan =
    [ "request_background_update_check: 30s deadline, operation \
       lock under biased select (shutdown wins), delay doubles from \
       START_POLL_INTERVAL capped 1s, launches updater once, \
       deadline resets after launch";
      "pid-update-loop: INITIAL_UPDATE_DELAY 5min, then \
       settings.update_interval (default 60s; settings error -> \
       60s), adopt_managed_updater when selection changes";
      "update_once: ensure_allowed per trigger (Cli/Manual/\
       Background), release_selection_unstable guard, selected \
       release + updater identity recheck before installer";
      "run_installer_script: fetch install.sh/install.ps1 (route \
       class Other, no request logging), run with package root \
       env, stderr tail 2KiB drained with 1s timeout, cancel kills \
       child + removes package staging; failure \"standalone Codex \
       updater exited with status {status}\" (+ \":\\n{detail}\" \
       when tail non-empty), request failure \"standalone Codex \
       updater request failed with status {status}\"";
      "restart after update: RESTART_RETRY_INTERVAL 50ms polls, \
       15s budget in restart path; next check 100ms after \
       transient, 60s after success/skip, 30s after failure";
      "manual_update: request via updater socket, response capped \
       16KiB, 5s read timeout, 29s/30s deadline dance with 50ms \
       polls, unsupported -> UNSUPPORTED_MESSAGE; legacy pid file \
       + supported -> migration::run instead";
      "migration: legacy standalone -> dedicated package, same \
       installer, selection + pid namespaces switched under locks";
      "release_pruning: keep current + selected + running releases, \
       prune others by age/count, owned-mount check before delete, \
       selection identity from canonical path digest" ]

  (* install_lock: flock-style exclusive file lock under root,
     RAII drop releases; contention waits (async) rather than
     failing.  background_command: detached spawn with null stdio
     + process group / CREATE_NO_WINDOW. *)
  let install_lock_plan =
    [ "acquire_install_lock(root): create lock file, exclusive \
       flock, guard drop unlocks; held across staging+publish only, \
       never across confirmation" ]

  (* diagnostics/telemetry: payload emit is fire-and-forget JSON;
     failure_reason/failure_tags classification table;
     HANDOFF_ENV carries settings tags across daemon handoff;
     settings_tags = 4 fixed tags from settings file. *)
  let telemetry_handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"
  let windows_detach_restricted = "windows_detach_restricted"

  (* backend/stderr_log: nonblocking writer, queue 64 records,
     record cap 16KiB, current log cap 1MiB, previous tail 256KiB
     preserved on prune; append mode enabled per-platform. *)
  let stderr_previous_max_bytes = 256 * 1024
  let stderr_current_max_bytes = 1024 * 1024
  let stderr_queued_records = 64
  let stderr_max_record_bytes = 16 * 1024

  let stderr_record_decision ~queued ~record_bytes =
    if queued >= stderr_queued_records then `Drop_queue_full
    else if record_bytes > stderr_max_record_bytes then `Truncate
    else `Queue

  (* backend/windows: elevation check, process open with access
     rights (None on not-found), job object assignment, pid
     identity via creation time.  Non-windows: ensure_not_elevated
     is a no-op success. *)
  let windows_plan =
    [ "is_elevated via token elevation; ensure_not_elevated errors \
       before install/update entry points";
      "open_with_access: ERROR_INVALID_PARAMETER/not-found -> None, \
       other errors propagate; process_job creates job + assigns";
      "validate_selection: current junction/symlink target inside \
       releases, entrypoint exists" ]

  (* remote_control_client (daemon side): enable/disable/pairing
     over the unix control socket websocket. *)
  let rc_ready_timeout_secs = 10
  let rc_pairing_timeout_secs = 35
  let rc_request_id = 2
  let rc_initialize_request_id = 1
  let rc_invalid_params_code = -32602

  let rc_client_plan =
    [ "connect_with_retry to control socket; initialize id=1; \
       remote-control request id=2";
      "legacy fallback: -32602 invalid params -> retry same method \
       without params (older servers); other error -> \"{method} \
       failed: {message}\"; second -32602 -> \"{method} rejected \
       legacy params\"";
      "enable: connected enable response completes immediately; \
       otherwise wait for remoteControl/statusChanged connected \
       until 10s ready timeout, then report connecting (not an \
       error); errored status surfaces";
      "pairing: manual code requested, 35s pairing timeout, status \
       notifications do not extend the response deadline";
      "status mapping enable/disable/notification -> common shape \
       (status, server name, installation id, environment id)" ]
end

(* ---------------------------------------------------------------- *)
(* Remote_runtime: remote-control transport + remote client bodies. *)
(* ---------------------------------------------------------------- *)

module Remote_runtime = struct
  let protocol_version = "3"
  let installation_id_header = "x-codex-installation-id"
  let subscribe_cursor_header = "x-codex-subscribe-cursor"
  let ping_interval_secs = 10
  let pong_timeout_secs = 60
  let active_idle_timeout_secs = ping_interval_secs * 3
  let account_id_retry_interval_secs = 1
  let reconnect_backoff_initial_secs = 5
  let reconnect_backoff_reset_after_secs = 60
  let reconnect_backoff_cap_secs = 30
  let websocket_connect_timeout_secs = 30
  let connection_shutdown_timeout_secs = 5
  let not_found_detail = "Remote app server not found"
  let pairing_timeout_secs = 30
  let response_body_max_bytes = 4096
  let server_token_refresh_skew_secs = 5 * 60
  let client_idle_timeout_secs = 10 * 60
  let idle_sweep_interval_secs = 30
  let transport_event_send_timeout_ms = 5000 (* 10ms under cfg(test) *)

  (* Reconnect backoff: initial 5s, doubles to 30s cap, resets to
     initial after a connection survives 60s; jitter applied by
     caller (round-12 Remote_control_ws). *)
  let next_backoff_secs ~current ~survived_secs =
    if survived_secs >= reconnect_backoff_reset_after_secs then
      reconnect_backoff_initial_secs
    else min reconnect_backoff_cap_secs (current * 2)

  (* Heartbeat: ping every 10s; pong deadline 60s; complete
     silence for 3 ping intervals (30s) forces reconnect even if
     pongs are not outstanding. *)
  type heartbeat_decision = Hb_ok | Hb_ping_due | Hb_reconnect

  let heartbeat ~since_last_ping_secs ~since_any_frame_secs
      ~pong_outstanding_secs =
    if
      since_any_frame_secs >= active_idle_timeout_secs
      || pong_outstanding_secs >= pong_timeout_secs
    then Hb_reconnect
    else if since_last_ping_secs >= ping_interval_secs then Hb_ping_due
    else Hb_ok

  (* mod.rs session/enrollment state. *)
  let session_plan =
    [ "RemoteControlStartConfig + Policy (allowed/disabled-by-\
       requirements) + StartupMode; disabled env var taken once \
       (take_remote_control_disabled_env removes it)";
      "errors: RemoteControlUnavailable, RemoteControlDisabledBy\
       Requirements, RemoteControlEnableError -- Display verbatim \
       in processor mapping (round 11)";
      "enrollment state: selection (persisted vs fresh), lease \
       guard (Drop releases), single-flight enroll/refresh";
      "QueuedServerEnvelope: per-(client,stream) bounded outbound \
       buffer with watch used-count; overflow drops oldest \
       non-reserved, reserved slots for responses";
      "desired_state: persisted enable preference reconciled at \
       startup and on enable/disable; persistence atomic write, \
       corrupt file -> default disabled + warn";
      "host_device: stable device id/name derivation from hostname \
       + installation id" ]

  (* controller.rs: start_remote_control spawns controller task;
     handle enable/disable/pairing/status with watch publication. *)
  let controller_plan =
    [ "start_remote_control(config) -> RemoteControlHandle; \
       controller owns session, enrollment, websocket task";
      "enable: policy gate -> enroll (or refresh) -> dial -> status \
       connecting -> connected/errored publication";
      "disable: cancel websocket, clear desired state, status \
       disabled; pairing only while enabled/connecting";
      "status watch: subscribers get current value immediately, \
       then changes only" ]

  (* websocket.rs runtime loop. *)
  let websocket_plan =
    [ "dial wss with headers: authorization, x-codex-installation-\
       id, protocol version 3, subscribe cursor when resuming; 30s \
       connect timeout";
      "account id missing -> retry every 1s without dialing (auth \
       not ready is not a connect failure, backoff untouched)";
      "inbound: client envelopes routed by (client_id, stream_id) \
       into client_tracker; ack frames advance outbound buffer; \
       ping->pong; close/error -> reconnect with backoff";
      "outbound: bounded buffer drain, segment splitting for large \
       envelopes (segment.rs), subscribe-cursor checkpoint on ack";
      "shutdown: 5s graceful close, then abort; token refresh \
       scheduled at expiry - 5min skew, refresh failure -> \
       re-enroll path";
      "connect error classification: 404 not-found detail -> \
       terminal unavailable; 401 -> refresh/re-enroll; 5xx/network \
       -> backoff retry (round-12 table)" ]

  (* client_tracker.rs: per-client connection state, idle sweep. *)
  let client_tracker_plan =
    [ "client idle 10min -> close; sweep every 30s; transport \
       event send timeout 5s (10ms in tests) then drop client";
      "bookkeep join set: finished client tasks reaped on sweep; \
       shutdown joins all with timeout";
      "duplicate client id replaces previous connection (old \
       closed first)" ]

  (* enroll.rs + server_api.rs + auth.rs. *)
  let enroll_plan =
    [ "enroll POST body: installation id, device name, protocol \
       version; response body capped 4096 bytes for error preview; \
       pairing code flow 30s timeout";
      "server token refresh when within 5min skew of expiry; \
       refresh rejection -> full re-enroll; account header forced \
       from auth (round 11)";
      "auth: bearer from stored enrollment, never logged; clients.rs \
       list/order/pairing-code validation; protocol.rs envelope \
       codec (client/stream ids, ack, segment reassembly)" ]

  (* app-server-remote-client crate bodies. *)
  let remote_connect_timeout_secs = 10
  let remote_initialize_timeout_secs = 10
  let remote_max_websocket_message_bytes = 128 lsl 20
  let uds_websocket_handshake_url = "ws://localhost/rpc"
  let remote_shutdown_timeout_secs = 5

  let remote_client_plan =
    [ "connect / connect_local_daemon (unix socket, handshake URL \
       ws://localhost/rpc, SocketPeerPolicy distinguishes daemon \
       vs generic ws); 10s connect + 10s initialize timeouts; max \
       message 128MiB";
      "initialize_params from connect args; metadata captured \
       (server version, codex home, platform family/os) with \
       getters None before initialize";
      "worker task: command channel (request/notify/resolve/reject/ \
       shutdown), pending map by RequestId, duplicate id rejected, \
       unknown server request -> -32601 wording (round 7)";
      "event_queue: MCP progress coalescing (round 7); \
       websocket_compression: zstd negotiation mirror of server \
       side, compressed frame decode, plain fallback";
      "shutdown: 5s drain then close; is_closed/closed() watch; \
       request_handle clone shares pending map, single-use reply \
       claim" ]

  let auth_token_supported ~scheme ~host_is_loopback =
    (* websocket_url_supports_auth_token: wss always, ws only
       loopback. *)
    scheme = "wss" || (scheme = "ws" && host_is_loopback)
end

(* ---------------------------------------------------------------- *)
(* Cloud_body + In_process embedder bodies.                          *)
(* ---------------------------------------------------------------- *)

module Cloud_body = struct
  let recovery_network_blocked =
    "The current network policy blocks cloud reconnection."

  let max_recovery_backoff_secs = 30
  let reopen_cloud_thread =
    "Cloud stream ended. Reopen the conversation to reconnect."

  let prepared_event_limit = 8
  let origin = "https://codex-cloud-backend.chatgpt.com"

  (* idle.rs recovery backoff: 500ms << min(attempts-1,6), capped
     30s; attempt budget 8s per try. *)
  let recovery_backoff_ms attempts =
    let shift = min (max (attempts - 1) 0) 6 in
    min (max_recovery_backoff_secs * 1000) (500 lsl shift)

  let recovery_attempt_timeout_secs = 8

  (* CloudOperation inventory (cloud.rs): every variant handled by
     the worker without forwarding; unsupported -> explicit error,
     never fake success.  Dropping a caller does not undo
     admission; mutations are never retried when the receiver is
     gone. *)
  let operations =
    [ "Request"; "ForkThread"; "PrepareThreadResume";
      "PrepareVisibleThread"; "CommitPreparedResume";
      "SelectLoadedThread"; "StartThreadWithEnvironment";
      "SubmitUserMessage"; "ThreadNameSaved"; "ProbeRestoredTurn";
      "UnsubscribeIfIdle"; "ResumeDisconnectedThread"; "Notify";
      "Resolve"; "Reject"; "Shutdown" ]

  let receipt_kinds = [ "Started(Turn)"; "Steered(Turn)"; "Duplicate" ]

  let cloud_plan =
    [ "channel-backed client: one owner for requests + retained \
       replies; events drained independently so a foreground \
       request cannot block its response";
      "SkillDownloads registry: register/cancel by thread, waiters \
       released on cancel or completion; cancel_skill_download \
       bool = was registered";
      "PendingLosses: loss delivery gated per thread \
       (should_deliver) so a reopened thread does not get the \
       stale loss event";
      "CloudRecoveryRelease::install: ack oneshot + timeout; \
       closed/expired -> BrokenPipe \"Cloud reconnection expired.\"; \
       restored turn id may carry terminal header after missing \
       final item";
      "worker (cloud_backend/mod.rs): Replies attachment state \
       machine -- active attachment, replay reserved frames, \
       foreground vs background event forwarding, replace/prepare/ \
       install replacement, detach unloads voice";
      "prepared resume: PREPARED_EVENT_LIMIT 8 buffered events; \
       check_prepared_stream; missing attachment settings -> bail \
       \"Cloud resume did not return attachment settings.\"";
      "loss reporting: reason from error, unsupported login or \
       transient classification (15s window), default \
       REOPEN_CLOUD_THREAD; cloud_error carries thread id";
      "voice worker shutdown 1s timeout; activation stream error \
       mapping; command_thread extraction for routing" ]

  (* auth.rs gates, in order. *)
  let auth_gates =
    [ ( "workload identity",
        "Cloud is unavailable with workload identity" );
      ("non-production backend", "Cloud requires the production ChatGPT backend");
      ( "managed execution requirements",
        "Cloud cannot enforce managed execution requirements" );
      ( "login requirements changed",
        "Managed Cloud login requirements changed. Reopen Codex to reload them." );
      ( "unsupported account",
        "This account is not supported by the cloud conversation preview." );
      ( "expired credential",
        "Your ChatGPT credential expired. Reopen Codex to reconnect." ) ]

  (* requests.rs unsupported-shape bails (explicit, not silent). *)
  let request_bails =
    [ "Read cloud turn items separately with thread/items/list.";
      "Use paginated history for cloud conversations.";
      "Cloud item anchors are not supported yet.";
      "These cloud conversation filters are not supported yet.";
      "The cloud returned an unsupported turn status.";
      "Recent Cloud history contains no displayable messages.";
      "Cloud title stream ended before completion" ]

  let submodule_plan =
    [ "events.rs: cloud event -> AppServerEvent mapping, unknown \
       turn status bail";
      "idle.rs: idle attachment recovery, transient classification, \
       RECOVERY_FAILED wording";
      "parked.rs: parked (background) attachments, loss -> \
       REOPEN_CLOUD_THREAD";
      "preview.rs: native thread preview read, empty-history bail";
      "realtime.rs: 30s request timeout, sideband close handling \
       (realtime_closes)";
      "thread_title.rs: title generation stream, 30s timeout + 30s \
       stream idle timeout";
      "visible.rs: visible background prepare, 8s timeout, same \
       attachment-settings bail";
      "account_plugins.rs / cloud_project.rs / model_defaults.rs: \
       catalog + project + model default fetches, 2s model-default \
       timeout, failures degrade to local defaults" ]
end

module In_process = struct
  let connection_id = 0
  let shutdown_timeout_secs = 5
  let shutdown_ack_timeout_secs = 35
  (* 35s = both bounded runtime drains + analytics 25s flush. *)
  let analytics_flush_budget_secs = 25

  (* server_notification_requires_delivery: guaranteed-delivery
     set when the event queue fills.  Built-in clients
     (codex_exec/codex-tui) keep MCP item boundaries; codex_exec
     additionally keeps goal/turn/usage/error(non-retry)/review-
     entered; everyone keeps process/sample/turn-completed/queue/
     settings/attachment/import/async-agent-message. *)
  type notif_kind =
    | Item_started_mcp
    | Item_completed_mcp
    | Item_completed_review
    | Item_completed_async_agent
    | Goal_updated
    | Goal_cleared
    | Turn_started
    | Turn_completed
    | Token_usage
    | Error_no_retry
    | Error_retry
    | Process_output
    | Process_exited
    | Sample_delta
    | Queue_changed
    | Settings_updated
    | Attachment_updated
    | Import_completed
    | Other

  let requires_delivery ~client_name kind =
    let builtin = client_name = "codex_exec" || client_name = "codex-tui" in
    if builtin && (kind = Item_started_mcp || kind = Item_completed_mcp)
    then true
    else if
      client_name = "codex_exec"
      && List.mem kind
           [ Goal_updated; Goal_cleared; Turn_started; Token_usage;
             Error_no_retry; Item_completed_review ]
    then true
    else
      List.mem kind
        [ Process_output; Process_exited; Sample_delta; Turn_completed;
          Queue_changed; Settings_updated; Attachment_updated;
          Import_completed; Item_completed_async_agent ]

  let start_args_fields =
    [ "arg0_paths"; "config"; "cli_overrides"; "loader_overrides";
      "strict_config"; "cloud_config_bundle";
      "embedded_network_policy"; "thread_config_loader"; "feedback";
      "log_db"; "state_db"; "environment_manager"; "config_warnings";
      "session_source"; "enable_codex_api_key_env"; "initialize";
      "channel_capacity (clamped >= 1)" ]

  let clamp_channel_capacity n = max 1 n

  let in_process_plan =
    [ "start: bootstrap storage + runtime, initialize handshake \
       in-process (connection id 0), config warnings after \
       initialize succeeds";
      "start_uninitialized: same runtime without handshake for \
       embedders that initialize themselves";
      "client messages: Request (oneshot + cancellation token), \
       Notification (optional processed ack -- startup \
       notifications ack, ordinary fire-and-forget), \
       ServerRequestResponse/Error, Shutdown (done ack)";
      "sender try_send: full/closed channel -> io error immediately, \
       never blocks the embedder; handle clone shares sender, \
       next_event drains server events";
      "outbound router: guaranteed-delivery notifications retained \
       when queue full (requires_delivery table), others dropped; \
       router shutdown does not wait for retained senders";
      "ThreadPermissionsReader: weak thread-manager ref, read \
       effective profile + workspace roots of a loaded thread, \
       error when runtime gone/thread unloaded";
      "shutdown: 5s runtime drain, ack budget 35s incl. analytics \
       flush; immediate request after start is accepted \
       (channel pre-created)" ]
end

(* ---------------------------------------------------------------- *)
(* Schema_gen: export.rs generation bodies + SDK generated bodies.   *)
(* ---------------------------------------------------------------- *)

module Schema_gen = struct
  let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
  let ignored_definitions = [ "Option<()>" ]
  let json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]

  let experimental_client_method_dependency_types =
    [ "AwsCredentialType"; "BedrockAwsProfile";
      "BedrockEnvironmentCredential"; "EnvironmentShellInfo";
      "EnvironmentStatusKind"; "FeedbackModelRequestShare";
      "GuardianAssessmentOutcome"; "GuardianRootEvidenceMessage";
      "GuardianRootEvidence"; "RemoteControlClient";
      "RemoteControlClientsListOrder"; "ThreadBackgroundTerminal";
      "ThreadGuardianAssessment"; "ThreadSearchOccurrence";
      "ThreadSearchTextRange"; "TurnSettingsUpdateStatus";
      "UserVerificationBiometricType"; "UserVerificationProof";
      "UserVerificationCancellationReason";
      "UserVerificationErrorDetails"; "UserVerificationFailureReason";
      "UserVerificationInvalidRequestReason"; "UserVerificationRpcError";
      "UserVerificationUnavailableReason" ]

  let special_definitions =
    [ "ClientNotification"; "ClientRequest"; "ServerNotification";
      "ServerRequest" ]

  let flat_v2_shared_definitions = [ "ClientRequest"; "ServerNotification" ]

  let v1_client_request_methods =
    [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

  let excluded_server_notifications_for_json =
    [ "rawResponseItem/completed"; "rawResponse/completed" ]

  type generate_ts_options = {
    generate_indices : bool;
    ensure_headers : bool;
    run_prettier : bool;
    experimental_api : bool;
  }

  let default_ts_options =
    { generate_indices = true; ensure_headers = true;
      run_prettier = true; experimental_api = false }

  (* generate_ts_with_options emission order. *)
  let ts_emission_order ~experimental_api =
    [ "StartupGatewayOAuthChangedNotification";
      "ClientRequest (+ v2/ tree)"; "client responses";
    ]
    @ (if experimental_api then [ "ThreadItemEntry (narrower)" ] else [])
    @ [ "ClientNotification"; "UserVerificationRpcError";
        "ModelProviderError"; "ServerRequest"; "server responses";
        "ServerNotification"; "ServerNotificationEnvelope" ]
    @ (if experimental_api then [] else [ "filter_experimental_ts" ])
    @ [ "index.ts (root + v2)"; "headers (parallel workers)";
        "prettier --write --log-level warn (if bin given)";
        "trim trailing whitespace" ]

  (* Header workers: available_parallelism clamped to file count,
     chunked div_ceil, scoped threads; panic -> "TypeScript header
     worker panicked".  Prettier failure -> "Prettier failed with
     status {status}", spawn failure context "Failed to invoke
     Prettier at {path}". *)
  let header_worker_count ~parallelism ~file_count =
    min (max 1 parallelism) (max 1 file_count)

  let header_chunk_size ~file_count ~workers =
    (file_count + workers - 1) / max 1 workers

  (* generate_json_with_experimental emission order. *)
  let json_emission_order =
    [ "RequestId"; "JSONRPCMessage"; "JSONRPCRequest";
      "JSONRPCNotification"; "JSONRPCResponse"; "JSONRPCError";
      "JSONRPCErrorError"; "ClientRequest"; "ServerRequest";
      "ClientNotification"; "ServerNotification";
      "v2::UserVerificationRpcError";
      "v2::StartupGatewayOAuthChangedNotification";
      "v2::ModelProviderError"; "client params"; "client responses";
      "server params"; "server responses"; "client notifications";
      "server notifications" ]

  let json_plan =
    [ "retain v1-dir schemas only if in JSON_V1_ALLOWLIST \
       (InitializeParams/Response)";
      "build_schema_bundle: namespace maps (v1/v2), definitions \
       deduped, $ref namespaced; collision/missing-ref errors \
       (round 9 Schema_ref)";
      "stable: filter_experimental_schema (fields + methods + \
       method-type definitions), write \
       codex_app_server_protocol.schemas.json pretty";
      "build_flat_v2_schema: v2 definitions flattened to root, \
       shared ClientRequest/ServerNotification kept, non-v2 refs \
       collected + rewritten, write \
       codex_app_server_protocol.v2.schemas.json";
      "stable: filter_experimental_json_files removes experimental \
       type files + entries; internal schema = RolloutLine only" ]

  (* Experimental filtering bodies (TS + JSON share the registry:
     experimental_fields() from protocol annotations). *)
  let filter_plan =
    [ "TS: filter_request_ts removes experimental method arms from \
       ClientRequest/ServerNotification type aliases (top-level \
       brace/union splitting, discriminator extraction), prunes \
       now-unused imports, removes experimental type files + index \
       entries, strips experimental fields per type file";
      "JSON: remove property from schema (nested anyOf/oneOf/allOf \
       walked), prune experimental method variants by \
       discriminator const, remove experimental method type \
       definitions from namespace maps";
      "definition_matches_type: bare name or ns::name suffix; \
       is_namespace_map distinguishes definition maps from schemas";
      "dependency types of experimental methods are removed even \
       though no stable method references them (24-type table)" ]

  (* SDK generated bodies. *)
  let sdk_plan =
    [ "sdk/typescript/src (2,330 lines hand-written): codex.ts/\
       thread.ts/appServer*.ts client over generated protocol types \
       (schema/typescript tree, 851 stable files round 12); \
       events/items/options shapes mirror ThreadItem union";
      "sdk/python generated/v2_all.py (15,896 lines): \
       datamodel-codegen over codex_app_server_protocol.v2.\
       schemas.json, pydantic BaseModel/RootModel, \
       populate_by_name, Literal discriminators, Field titles/\
       descriptions from schema";
      "sdk/python generated/notification_registry.py (320): method \
       -> params model registry for server notifications";
      "regeneration is deterministic from the flat v2 bundle: \
       same bundle -> same v2_all.py modulo codegen version header";
      "occx derivation: Codex_params_table + Codex_responses_table \
       descriptors are the source; TS/Python bodies are renderings, \
       registered here, not re-emitted" ]

  (* Pretty JSON: 2-space indent, keys in insertion order, trailing
     newline (write_pretty_json). *)
  let pretty_json_indent = 2
end

(* ---------------------------------------------------------------- *)
(* Goldens_exec: suite + insta execution semantics (registered).     *)
(* ---------------------------------------------------------------- *)

module Goldens_exec = struct
  let v2_suite_files = 193
  let tokio_tests = 1378
  let insta_snapshots = 6

  let suite_layout =
    [ "tests/all.rs: single integration binary, mod suite";
      "suite/{auth,conversation_summary,fuzzy_file_search,logging,\
       strict_config}.rs + suite/v2/*.rs (193 files)";
      "common/: test_app_server harness, mock_model_server, \
       analytics_server, auth_fixtures, config, responses, rollout, \
       rpc_delay, local_websocket_exec_server, models_cache, \
       json_logging" ]

  (* TestAppServer harness semantics. *)
  let harness_plan =
    [ "builder(): temp CODEX_HOME, mock model server, program/env/\
       args overrides, owned install dir staging (TEST_TMPDIR \
       sibling layout without path override)";
      "send_request(method, params) typed wrappers per method \
       (apps/plugin/marketplace/...); notifications awaited with \
       timeout, unmatched buffered";
      "mock responses: canned SSE streams, rpc_delay injection, \
       analytics capture server asserts event payloads";
      "each test spawns a real app-server child (stdio or local \
       websocket) -- execution deferred past the hard rule" ]

  (* insta execution rules (1.46.3, round-12 header semantics). *)
  type insta_mode = Insta_auto | Insta_always | Insta_never | Insta_force_pass

  let insta_mode_of_env = function
    | Some "always" -> Insta_always
    | Some "never" -> Insta_never
    | Some "force-pass" -> Insta_force_pass
    | _ -> Insta_auto (* CI env forces never-accept *)

  let insta_exec_plan =
    [ "INSTA_UPDATE=auto: new/changed snapshot writes .snap.new and \
       fails locally, fails without writing on CI";
      "INSTA_UPDATE=always accepts in place; never = compare only; \
       force-pass = pass + write .snap.new";
      "INSTA_FORCE_PASS / INSTA_FORCE_UPDATE legacy aliases; \
       INSTA_FILTER / INSTA_GLOB_FILTER select snapshots";
      "redactions applied before compare (ids, paths, timestamps); \
       expression + source recorded in header (round 12)";
      "cargo insta review/accept is the interactive accept path; \
       occx differential traces compare against the 6 committed \
       snapshots byte-wise after redaction" ]

  (* Differential trace registry: canonical traces from rounds
     10-12, compared as subsequences (extra notifications allowed
     only where marked optional). *)
  let differential_plan =
    [ "stdio handshake trace: initialize -> initialized -> \
       thread/start -> turn/start -> deltas -> turn/completed";
      "mock turn trace is occx-only (not upstream); upstream oracle \
       traces come from the suite harness recordings";
      "comparison: exact for responses/errors, subsequence for \
       notification streams, redacted ids/timestamps" ]
end

(* ---------------------------------------------------------------- *)
(* Precision: cross-cutting corners.                               *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("thread_list_default_limit", 25); ("thread_list_max_limit", 100);
      ("thread_list_max_filter_ids", 100);
      ("max_stream_search_term_bytes", 65536);
      ("dynamic_tool_name_max_len", 128);
      ("dynamic_tool_namespace_max_len", 64);
      ("dynamic_tool_namespace_description_max_len", 1024);
      ("drain_background_tasks_secs", 10);
      ("shutdown_threads_bound_secs", 10);
      ("daemon_probe_timeout_secs", 5);
      ("parallel_hash_buffer_bytes", 8388608);
      ("initial_update_delay_secs", 300);
      ("restart_retry_interval_ms", 50);
      ("installer_stderr_tail_bytes", 2048);
      ("background_check_deadline_secs", 30);
      ("manual_response_max_bytes", 16384);
      ("stderr_previous_max_bytes", 262144);
      ("stderr_current_max_bytes", 1048576);
      ("stderr_queued_records", 64);
      ("stderr_max_record_bytes", 16384);
      ("rc_ready_timeout_secs", 10); ("rc_pairing_timeout_secs", 35);
      ("rc_protocol_version", 3); ("rc_ping_interval_secs", 10);
      ("rc_pong_timeout_secs", 60); ("rc_active_idle_secs", 30);
      ("rc_backoff_initial_secs", 5); ("rc_backoff_cap_secs", 30);
      ("rc_backoff_reset_after_secs", 60);
      ("rc_connect_timeout_secs", 30);
      ("rc_client_idle_timeout_secs", 600);
      ("rc_idle_sweep_interval_secs", 30);
      ("remote_connect_timeout_secs", 10);
      ("remote_max_message_bytes", 134217728);
      ("cloud_prepared_event_limit", 8);
      ("cloud_max_recovery_backoff_secs", 30);
      ("in_process_shutdown_secs", 5);
      ("in_process_shutdown_ack_secs", 35) ]

  let corners =
    [ "limit 0 clamps to 1 everywhere (list/turns/items/\
       occurrences); no invalid_params for small limits";
      "projectId empty: invalid_request in thread/start + metadata \
       update, invalid_params in thread/list";
      "sandbox+permissions wording identical in start/resume/fork";
      "start error mapping has UnsupportedOperation->method_not_found \
       arm; resume mapping does not";
      "response before thread/started notification (start); \
       token-usage + goal snapshot after response (resume)";
      "auto-update-version comparison is exact bytes, no trim";
      "package presence counts dangling symlinks (metadata, not \
       exists)";
      "confirmation happens before operation lock; install lock \
       after; selection rechecked under both";
      "rc backoff resets only after 60s survival, not on connect";
      "cloud mutation never retried after receiver drop; receipt \
       Duplicate carries identity only";
      "in-process guaranteed delivery depends on client_name string \
       exact match (codex_exec/codex-tui)";
      "experimental TS filter runs before index generation; header \
       + prettier + trim last, in that order";
      "flat v2 bundle built from the (possibly filtered) bundle, \
       not from raw schemas" ]

  (* Registry summary for COVERAGE / integrator. *)
  let sections =
    [ ("Thread_body+Thread_resume+Thread_fork_list",
       "thread_processor.rs 7333 + thread_lifecycle.rs 1677");
      ("Daemon_machinery",
       "app-server-daemon install/update/rc-client/stderr/windows");
      ("Remote_runtime",
       "remote_control transport + app-server-remote-client");
      ("Cloud_body+In_process",
       "cloud.rs + cloud_backend/* + in_process.rs");
      ("Schema_gen", "export.rs 3142 + sdk ts/python generated");
      ("Goldens_exec", "app-server/tests suite+harness, insta exec");
      ("Precision", "constants + corners") ]

  let summary_json () =
    J.obj
      [ ("sections", J.int (List.length sections));
        ("constants", J.int (List.length constants));
        ("corners", J.int (List.length corners));
        ( "transport_ws",
          J.bool (Transport.channel_capacity > 0) ) ]
end
