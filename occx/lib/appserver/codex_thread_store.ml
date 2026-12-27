(* Thread/turn state machine + in-memory store (T8 second pass).
   Upstream: app-server/src/thread_state.rs, thread_status.rs,
   request_processors/thread_processor.rs, thread_lifecycle.rs,
   turn_processor.rs, thread_goal_processor.rs,
   thread_queue_processor.rs, thread_attachments.rs,
   thread_sections.rs, thread_list_state.rs, thread_read_state.rs,
   thread_memory.rs, turn_admission.rs; wire shapes from
   app-server-protocol/src/protocol/v2/{thread,turn,thread_data,
   thread_list}.rs (field names verbatim via codex_protocol.ml).
   Reuse note: ococ lib/session*.ml carries opencode session
   semantics (lion criterion: rewrite surface); only the generic
   hashtable-store shape is shared.  Core execution is a hook:
   the integrator wires codex_turn (provider+tools) through
   [core_hook]; default hook leaves the turn inProgress.
   Rollout persistence/resume-from-disk + UUIDv7 ids landed in
   the deep round (end of file).  Remaining: SQLite projection
   (OCCX-009, explicit error upstream), guardian/realtime turns,
   multi-agent thread tree. *)

module J = Codex_json
module P = Codex_protocol

type turn_status = In_progress | Completed | Interrupted | Failed

let turn_status_string = function
  | In_progress -> "inProgress"
  | Completed -> "completed"
  | Interrupted -> "interrupted"
  | Failed -> "failed"

type turn = {
  id : string;
  client_turn_id : string option;
  root_turn_id : string option;
  (* Rollout ordinal of this turn's turn_started line once
     persisted (thread-store HistoryCursor anchor); -1 until
     then.  Session_meta is ordinal 0, first turn 1. *)
  mutable ordinal : int;
  (* Rollout ordinal of the terminal event_msg line
     (thread_turns.rollout_end_ordinal); -1 until persisted *)
  mutable end_ordinal : int;
  mutable status : turn_status;
  started_at : int option;
  started_ms : float;
  mutable completed_at : int option;
  mutable duration_ms : int option;
  mutable items : J.t list; (* ThreadItem JSON, insertion order *)
  mutable error : J.t option;
  input : J.t; (* raw UserInput array *)
  (* core TurnKind: regular | review | compact; review and
     compact turns reject steering (check_steer) *)
  kind : string;
}

type goal = {
  objective : string;
  status : string; (* active|paused|blocked|usageLimited|budgetLimited|complete *)
  token_budget : int option;
  tokens_used : int;
  time_used_seconds : int;
  created_at : int;
  updated_at : int;
}

type queued = {
  queue_id : string;
  input : J.t;
  client_user_message_id : string;
  responsesapi_client_metadata : (string * string) list option;
  mutable position : int;
}

type thread = {
  id : string;
  session_id : string;
  mutable name : string option;
  mutable model : string option;
  mutable model_provider : string;
  mutable cwd : string;
  ephemeral : bool;
  created_at : int;
  mutable updated_at : int;
  mutable archived : bool;
  mutable preview : string;
  mutable turns : turn list;
  mutable active_turn_id : string option;
  mutable goal : goal option;
  mutable queue : queued list;
  mutable attachments : J.t list;
  mutable section_id : string option;
  mutable section_name : string option;
  mutable section_appearance : (string option * string option) option;
  (* StoredThread.project_id: assigned by project/import or
     thread/metadata/update, cleared by "" or project/delete. *)
  mutable project_id : string option;
  mutable metadata : (string * J.t) list;
  mutable settings : J.t option;
  mutable memory_mode : string;
  mutable elicitation_count : int;
  mutable subscribed : bool;
  forked_from_id : string option;
  parent_thread_id : string option;
  (* Resolved per-thread settings echoed in the start/resume/fork
     response tail (config_snapshot upstream): thread/start
     overrides land here instead of being dropped. *)
  mutable approval_policy : J.t;
  mutable approvals_reviewer : string;
  mutable sandbox_policy : J.t;
  (* ActivePermissionProfile {id, extends} or Null when the
     sandbox came from a legacy sandbox_mode / sandbox param
     (config_snapshot.active_permission_profile upstream) *)
  mutable active_permission_profile : J.t;
  mutable reasoning_effort : string option;
  (* Saved disabled plugin ids (config_snapshot
     .disabled_plugin_ids upstream; unit round 23):
     replaced by thread/settings/update and turn/start
     disabledPluginIds, preserved on absent/null, cleared
     by [], inherited by forks, echoed in the
     start/resume/fork tails and the settings snapshot. *)
  mutable disabled_plugin_ids : string list;
  history_mode : string; (* "paginated" | "legacy" *)
  originator : string option;
  mutable loaded : bool;
  mutable rollout_path : string option;
  mutable next_rollout_ordinal : int;
  mutable persisted_turns : int;
  (* StoredThread.model (thread_from_stored_thread): the model
     recorded in persisted metadata, null until a turn or a
     resume writes it; the live resolved [model] only shows on
     loaded views (entry 656). *)
  mutable stored_model : string option;
  (* thread/read includeTurns on a loaded unmaterialized
     paginated thread persist_thread()s the session_meta, but
     the paginated projection has no turn rows yet, so
     list_turns stays unsupported (-32601) for read/resume/
     turns-list until a turn persists or archive materializes
     the projection (load_live_thread_view, entry 656). *)
  mutable list_turns_unsupported : bool;
  mutable recency_at : int;
  (* Durable read receipt (ThreadReadState): firstUnread position
     JSON or None when read; revision is an opaque uuid rotated
     on every change. *)
  mutable read_first_unread : J.t option;
  mutable read_revision : string;
  (* thread/metadata/update gitInfo patch, stored projection
     (thread_from_stored_thread git_info); Null until set. *)
  mutable git_info : J.t;
  (* Thread.daybreakEnabled: staged at thread/start, flipped by
     thread/metadata/update, inherited by forks, persisted in
     session_meta (cyber_access_program.rs). *)
  mutable daybreak_enabled : bool option;
  (* state_5.threads.tokens_used projection: total tokens from
     thread/tokenUsage/updated (state runtime upsert). *)
  mutable tokens_used : int;
  (* Last thread/tokenUsage/updated payload (tokenUsage object)
     for resume/fork restored-usage replay. *)
  mutable last_token_usage : J.t option;
  (* turns inherited by fork: present in memory, never
     re-persisted or projected into this thread's rollout/
     history (fork rollout is session_meta + settings only,
     ordinals continuing from the source) *)
  mutable inherited_turns : int;
  (* SessionIsolation::Explicit (isolatedDynamicTools with
     explicit instructions): running resume is rejected *)
  mutable isolated : bool;
  (* SessionSource::SubAgent(ThreadSpawn) + multi_agent_version
     from session_meta: parent-owned v2 children resume only
     through their parent (thread_processor 541) *)
  mutable subagent_thread_spawn : bool;
  mutable multi_agent_version : string option;
  (* SessionSource as stored in session_meta (protocol.rs
     lowercase/snake wire: "vscode", {"subagent":{"thread_spawn":
     {...}}}); thread_json converts to the app-server Thread
     source shape ({"subAgent":{"thread_spawn":{...}}}). *)
  mutable source : J.t;
  (* Saved top-level runtime workspace roots (session_meta /
     thread_settings_applied); None = unknown (default [cwd]),
     Some [] = explicitly no roots (542 root restore). *)
  mutable runtime_workspace_roots : string list option;
  (* cwd recorded alongside the saved roots, for resume
     retargeting (replace_path_and_deduplicate). *)
  mutable saved_roots_cwd : string option;
  (* Live environment selection (thread_environments.rs,
     deepening64): None = server defaults (local/cwd/roots),
     Some array = the explicit selection, including [] after
     an empty turn/start override.  Only loaded threads
     report it; unloaded reads report null and cold resume
     reselects defaults. *)
  mutable environment_selection : J.t option;
  (* Saved side-chat provenance (unit round 34):
     attached_to_thread_id is set by thread/fork
     attachToSource (session_meta attached_thread +
     forked_from_id), thread_source by the fork
     threadSource param (session_meta thread_source);
     thread/delete verifies both plus forked_from_id
     before deleting a saved side chat with its root. *)
  mutable attached_to_thread_id : string option;
  mutable thread_source : string option;
}

type section = {
  section_id : string;
  mutable section_name : string;
  mutable section_appearance : (string option * string option) option;
}

type project = {
  project_id : string;
  mutable project_name : string;
  mutable roots : string list;
  mutable metadata : (string * string) list;
  idempotency_key : string;
  mutable project_position : int;
  created_at : int;
  mutable updated_at : int;
}

(* Core execution hook (depth pass): given thread+turn (raw input
   on [turn.input]), run one real core turn -- provider round(s) +
   tool execution, wired by the integrator to codex_turn /
   codex_tools_runtime -- and report everything app-server must
   surface, in upstream order:
   - [notifications]: extra server notifications (wire, params)
     emitted after the turn/start response, before item events
     (e.g. thread/tokenUsage/updated, warning).
   - [items]: completed ThreadItem JSON objects produced by the
     turn (commandExecution, fileChange, mcpToolCall, reasoning,
     ...); each is emitted as item/started + item/completed and
     appended to [turn.items] in order.
   - [final_text]: agent message text; [Some] completes the turn
     (item/started -> item/agentMessage/delta -> item/completed ->
     turn/completed).  Streaming deltas during the round are the
     integrator's to emit via [notifications] only in this
     synchronous shape; a streaming hook is a contract change.
   - [error]: [Some message] fails the turn: "error" notification
     (ErrorNotification { error: TurnError, willRetry: false,
     threadId, turnId }) then turn/completed with status failed.
   All-empty result keeps the turn inProgress (no core wired);
   turn/interrupt then finishes it. *)
type core_turn_result = {
  notifications : (string * J.t) list;
  items : J.t list;
  final_text : string option;
  (* Streamed agent-message deltas in arrival order; when
     non-empty they are emitted as item/agentMessage/delta
     chunks instead of one delta carrying the whole text
     (bespoke_event_handling delta arms). *)
  deltas : string list;
  (* Notifications emitted after the agent item completes and
     before thread/status/changed + turn/completed, upstream
     order (thread/tokenUsage/updated, account/rateLimits/
     updated). *)
  trailing_notifications : (string * J.t) list;
  (* The final agentMessage ThreadItem as produced by core
     (provider item id preserved, e.g. msg_...); None lets the
     server synthesize one from final_text. *)
  final_item : J.t option;
  error : string option;
}

let core_pending =
  {
    notifications = [];
    items = [];
    final_text = None;
    deltas = [];
    trailing_notifications = [];
    final_item = None;
    error = None;
  }

let core_text ?(notifications = []) ?(items = []) ?(deltas = [])
    ?(trailing_notifications = []) ?final_item text =
  {
    notifications;
    items;
    final_text = Some text;
    deltas;
    trailing_notifications;
    final_item;
    error = None;
  }

let core_error ?(notifications = []) ?(items = [])
    ?(trailing_notifications = []) message =
  {
    notifications;
    items;
    final_text = None;
    deltas = [];
    trailing_notifications;
    final_item = None;
    error = Some message;
  }

type core_hook = { run_turn : thread -> turn -> core_turn_result }

let no_core_hook = { run_turn = (fun _ _ -> core_pending) }

type store = {
  threads : (string, thread) Hashtbl.t;
  mutable order : string list; (* creation order, newest last *)
  sections : (string, section) Hashtbl.t;
  projects : (string, project) Hashtbl.t;
  (* Idempotency keys whose project was deleted: replaying
     one rejects instead of recreating (state
     project_idempotency_keys rows survive deletion). *)
  mutable deleted_project_keys : string list;
  mutable next_id : int;
  mutable core : core_hook;
}

let create () =
  let sections = Hashtbl.create 4 in
  (* Built-in pinned section seeded by the state migration
     (PINNED_THREAD_SECTION_ID / "Pinned", no appearance). *)
  Hashtbl.replace sections "01984de2-8f74-7c91-a3b2-5c5e937cf318"
    {
      section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318";
      section_name = "Pinned";
      section_appearance = None;
    };
  {
    threads = Hashtbl.create 16;
    order = [];
    sections;
    projects = Hashtbl.create 4;
    deleted_project_keys = [];
    next_id = 0;
    core = no_core_hook;
  }

let now_seconds () = int_of_float (Unix.time ())

(* UUIDv7 (RFC 9562): 48-bit unix-ms timestamp, version 7,
   variant 10, random tail from /dev/urandom.  Upstream ThreadId/
   TurnId are UUIDv7; this replaces the sequential-id stub. *)
let uuid_v7 () =
  let ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
  let rand = Bytes.create 10 in
  (match open_in_bin "/dev/urandom" with
  | ic ->
      really_input ic rand 0 10;
      close_in ic
  | exception Sys_error _ ->
      for i = 0 to 9 do
        Bytes.set rand i (Char.chr (Random.int 256))
      done);
  let b = Bytes.make 16 '\000' in
  for i = 0 to 5 do
    Bytes.set b i
      (Char.chr
         (Int64.to_int
            (Int64.logand
               (Int64.shift_right_logical ms (8 * (5 - i)))
               0xffL)))
  done;
  Bytes.set b 6
    (Char.chr (0x70 lor (Char.code (Bytes.get rand 0) land 0x0f)));
  Bytes.set b 7 (Bytes.get rand 1);
  Bytes.set b 8
    (Char.chr (0x80 lor (Char.code (Bytes.get rand 2) land 0x3f)));
  for i = 9 to 15 do
    Bytes.set b i (Bytes.get rand (i - 6))
  done;
  let hex i = Printf.sprintf "%02x" (Char.code (Bytes.get b i)) in
  Printf.sprintf "%s%s%s%s-%s%s-%s%s-%s%s-%s%s%s%s%s%s" (hex 0) (hex 1)
    (hex 2) (hex 3) (hex 4) (hex 5) (hex 6) (hex 7) (hex 8) (hex 9)
    (hex 10) (hex 11) (hex 12) (hex 13) (hex 14) (hex 15)

let is_uuid_v7 s =
  String.length s = 36
  && s.[8] = '-' && s.[13] = '-' && s.[18] = '-' && s.[23] = '-'
  && s.[14] = '7'
  && (s.[19] = '8' || s.[19] = '9' || s.[19] = 'a' || s.[19] = 'b')

(* Upstream ids are UUIDv7 (ThreadId/TurnId); [prefix] is kept
   for call-site readability and dropped on the wire. *)
let fresh_id store _prefix =
  store.next_id <- store.next_id + 1;
  uuid_v7 ()

let add_thread store thread =
  Hashtbl.replace store.threads thread.id thread;
  if not (List.mem thread.id store.order) then
    store.order <- store.order @ [ thread.id ];
  thread

(* SandboxPolicy wire shape (v2/permissions.rs, tag "type"
   camelCase): workspaceWrite carries all four fields (serde
   defaults are still serialized), readOnly networkAccess,
   dangerFullAccess/externalSandbox bare-ish.  SandboxMode
   (thread/start "sandbox" param) maps onto these. *)
let sandbox_policy_of_mode = function
  | "read-only" ->
      J.Object
        [ ("type", J.String "readOnly"); ("networkAccess", J.Bool false) ]
  | "danger-full-access" ->
      J.Object [ ("type", J.String "dangerFullAccess") ]
  | _ ->
      J.Object
        [
          ("type", J.String "workspaceWrite");
          ("writableRoots", J.Array []);
          ("networkAccess", J.Bool false);
          ("excludeTmpdirEnvVar", J.Bool false);
          ("excludeSlashTmp", J.Bool false);
        ]

let default_sandbox_policy = sandbox_policy_of_mode "workspace-write"

(* Built-in permission profiles (protocol models.rs
   BUILT_IN_PERMISSION_PROFILE_* + core config/permissions.rs
   builtin_permission_profile / default_builtin_permission_
   profile_name): :read-only / :workspace /
   :danger-full-access map onto the legacy sandbox policies;
   a named profile resolves through [permissions.<name>]
   extends ancestry (config permissions_toml.rs
   resolve_profile error wording verbatim, loader prefix
   "failed to load configuration: " added by callers). *)
let active_profile_json id extends =
  J.Object
    [ ("id", J.String id); ("extends", J.opt_string extends) ]

let sandbox_of_builtin_profile = function
  | ":read-only" -> Some (sandbox_policy_of_mode "read-only")
  | ":workspace" -> Some (sandbox_policy_of_mode "workspace-write")
  | ":danger-full-access" ->
      Some (sandbox_policy_of_mode "danger-full-access")
  | _ -> None

let resolve_permission_profile config profile_id =
  match sandbox_of_builtin_profile profile_id with
  | Some sandbox ->
      Ok (sandbox, active_profile_json profile_id None)
  | None ->
      if
        String.length profile_id > 0 && profile_id.[0] = ':'
      then
        Error
          (Printf.sprintf
             "default_permissions refers to unknown built-in \
              profile `%s`"
             profile_id)
      else
        match J.find "permissions" config with
        | Some (J.Object entries) -> (
            let rec ancestry seen name child =
              if List.mem name seen then
                Error
                  (Printf.sprintf
                     "permissions profile inheritance cycle \
                      detected: %s"
                     (String.concat " -> "
                        (List.rev (name :: seen))))
              else
                match List.assoc_opt name entries with
                | Some profile ->
                    let extends =
                      J.string_field "extends" profile
                    in
                    (match extends with
                    | None -> Ok (name, profile)
                    | Some parent -> (
                        match sandbox_of_builtin_profile parent with
                        | Some _ -> Ok (parent, profile)
                        | None ->
                            if
                              String.length parent > 0
                              && parent.[0] = ':'
                            then
                              Error
                                (Printf.sprintf
                                   "permissions profile `%s` \
                                    cannot extend unsupported \
                                    built-in profile `%s`"
                                   name parent)
                            else
                              ancestry (name :: seen) parent
                                (Some name)))
                | None -> (
                    match child with
                    | None ->
                        Error
                          (Printf.sprintf
                             "default_permissions refers to \
                              undefined profile `%s`"
                             name)
                    | Some child_name ->
                        Error
                          (Printf.sprintf
                             "permissions profile `%s` extends \
                              undefined profile `%s`"
                             child_name name))
            in
            match ancestry [] profile_id None with
            | Error _ as e -> e
            | Ok (root, _profile) ->
                let sandbox =
                  Option.value (sandbox_of_builtin_profile root)
                    ~default:(sandbox_policy_of_mode "read-only")
                in
                let extends =
                  match List.assoc_opt profile_id entries with
                  | Some profile ->
                      J.string_field "extends" profile
                  | None -> None
                in
                Ok
                  ( sandbox,
                    active_profile_json profile_id extends ))
        | _ ->
            Error
              "default_permissions requires a `[permissions]` table"

let create_thread store ~model ~model_provider ~cwd ~ephemeral
    ?forked_from_id ?parent_thread_id
    ?(approval_policy = J.String "on-request")
    ?(approvals_reviewer = "user") ?sandbox_policy
    ?(active_permission_profile = J.Null) ?reasoning_effort
    ?history_mode ?originator ?daybreak_enabled () =
  let id = fresh_id store "thread" in
  let now = now_seconds () in
  add_thread store
    {
      id;
      session_id = id;
      name = None;
      model;
      model_provider;
      cwd;
      ephemeral;
      created_at = now;
      updated_at = now;
      archived = false;
      preview = "";
      turns = [];
      active_turn_id = None;
      goal = None;
      queue = [];
      attachments = [];
      section_id = None;
      section_name = None;
      section_appearance = None;
      project_id = None;
      metadata = [];
      settings = None;
      memory_mode = "enabled";
      elicitation_count = 0;
      subscribed = true;
      forked_from_id;
      parent_thread_id;
      approval_policy;
      approvals_reviewer;
      sandbox_policy =
        Option.value sandbox_policy ~default:default_sandbox_policy;
      active_permission_profile;
      reasoning_effort;
      disabled_plugin_ids = [];
      (* thread_start_task: history_mode.or(paginated when not
         ephemeral and the store supports paginated lists) *)
      history_mode =
        (match history_mode with
        | Some mode -> mode
        | None -> "paginated");
      originator;
      loaded = true;
      rollout_path = None;
      next_rollout_ordinal = 0;
      persisted_turns = 0;
      stored_model = None;
      list_turns_unsupported = false;
      recency_at = now;
      read_first_unread = None;
      read_revision = "initial:" ^ id;
      git_info = J.Null;
      daybreak_enabled;
      tokens_used = 0;
      last_token_usage = None;
      inherited_turns = 0;
      isolated = false;
      subagent_thread_spawn = false;
      multi_agent_version = None;
      source = J.String "vscode";
      runtime_workspace_roots = None;
      saved_roots_cwd = None;
      environment_selection = None;
      attached_to_thread_id = None;
      thread_source = None;
    }

(* ThreadId equality is on the parsed uuid (unit-test round
   2): any accepted form (uppercase/braced/urn/simple) names
   the stored lowercase hyphenated id; a malformed id simply
   misses, parse-error wording stays with the caller. *)
let normalized_id id =
  Option.value
    (Codex_appserver_unit_thread_id_parse_normalize_semantics
     .normalized id)
    ~default:id

let find store id = Hashtbl.find_opt store.threads (normalized_id id)

let remove store id =
  let id = normalized_id id in
  let existed = Hashtbl.mem store.threads id in
  Hashtbl.remove store.threads id;
  store.order <- List.filter (fun x -> x <> id) store.order;
  existed

let list_threads store ~archived =
  store.order
  |> List.filter_map (find store)
  |> List.filter (fun t -> t.archived = archived)
  |> List.rev (* newest first, upstream thread/list default sort *)

(* App-server Thread.source shape from the stored SessionSource:
   plain kinds stay strings; subagent variants become
   {"subAgent": {"thread_spawn": {...snake fields with
   agent_path/agent_nickname/agent_role nulls}}} (oracle read of
   a crafted subagent rollout). *)
let thread_source_json thread =
  match thread.source with
  | J.Object [ ("subagent", J.Object [ (variant, payload) ]) ] ->
      let payload =
        match (variant, payload) with
        | "thread_spawn", J.Object fields ->
            let ensure key fields =
              if List.mem_assoc key fields then fields
              else fields @ [ (key, J.Null) ]
            in
            J.Object
              (fields |> ensure "agent_path" |> ensure "agent_nickname"
             |> ensure "agent_role")
        | _ -> payload
      in
      J.Object [ ("subAgent", J.Object [ (variant, payload) ]) ]
  | other -> other

(* Source-kind classification for thread/list sourceKinds
   (filters.rs source_kind_matches + interactive default). *)
let source_kind_of thread =
  match thread.source with
  | J.String "cli" -> "cli"
  | J.String "vscode" -> "vscode"
  | J.String "exec" -> "exec"
  | J.String "mcp" -> "appServer"
  | J.Object [ ("subagent", J.Object [ (variant, _) ]) ] -> (
      match variant with
      | "review" -> "subAgentReview"
      | "compact" -> "subAgentCompact"
      | "thread_spawn" -> "subAgentThreadSpawn"
      | _ -> "subAgentOther")
  | J.Object [ ("subagent", J.String _) ] -> "subAgentOther"
  | _ -> "unknown"

let effective_roots thread =
  match thread.runtime_workspace_roots with
  | Some roots -> roots
  | None -> [ thread.cwd ]

let thread_status_json thread =
  if not thread.loaded then P.thread_status_not_loaded
  else if thread.active_turn_id <> None then
    J.Object
      [ ("type", J.String "active"); ("activeFlags", J.Array []) ]
  else P.thread_status_idle

(* TurnItemsView (thread_data.rs): notLoaded (no items),
   summary (first user + final agent item, the stored summary
   projection), full (every item). *)
type items_view = Not_loaded | Summary | Full

let items_view_string = function
  | Not_loaded -> "notLoaded"
  | Summary -> "summary"
  | Full -> "full"

let summary_items (turn : turn) =
  let first_user =
    List.find_opt
      (fun item -> J.string_field "type" item = Some "userMessage")
      turn.items
  in
  let last_agent =
    List.fold_left
      (fun acc item ->
        if J.string_field "type" item = Some "agentMessage" then
          Some item
        else acc)
      None turn.items
  in
  match (first_user, last_agent) with
  | Some user, Some agent -> [ user; agent ]
  | Some user, None -> [ user ]
  | None, Some agent -> [ agent ]
  | None, None -> []

let last_agent_item (turn : turn) =
  List.fold_left
    (fun acc item ->
      if J.string_field "type" item = Some "agentMessage" then Some item
      else acc)
    None turn.items

(* Turn object in declaration order (thread_data.rs Turn).
   [started_at_override] lets the turn/start response carry
   startedAt:null while turn/started carries the real value. *)
let turn_json ?(view = Full) ?started_at_override (turn : turn) =
  let items =
    match view with
    | Not_loaded -> []
    | Summary -> summary_items turn
    | Full -> turn.items
  in
  let started_at =
    match started_at_override with
    | Some value -> value
    | None -> turn.started_at
  in
  J.Object
    [
      ("id", J.String turn.id);
      ("clientTurnId", J.opt_string turn.client_turn_id);
      ("rootTurnId", J.opt_string turn.root_turn_id);
      ("items", J.Array items);
      ("itemsView", J.String (items_view_string view));
      ("status", J.String (turn_status_string turn.status));
      ("error", Option.value turn.error ~default:J.Null);
      ( "startedAt",
        match started_at with Some n -> J.int n | None -> J.Null );
      ( "completedAt",
        match turn.completed_at with Some n -> J.int n | None -> J.Null );
      ( "durationMs",
        match turn.duration_ms with Some n -> J.int n | None -> J.Null );
    ]

(* turn/completed notification turn (bespoke_event_handling
   turn_completed_notification): summary view carrying only the
   last agent message, or notLoaded with no items. *)
let turn_completed_json (turn : turn) =
  match last_agent_item turn with
  | Some item ->
      let base = turn_json ~view:Summary turn in
      (match base with
      | J.Object fields ->
          J.Object
            (List.map
               (fun (k, v) -> if k = "items" then (k, J.Array [ item ]) else (k, v))
               fields)
      | other -> other)
  | None -> turn_json ~view:Not_loaded turn

(* Normalize an explicit environments selection for the
   Thread.environments projection: roots default to [cwd]
   when omitted (thread_environments.rs late subscriber). *)
let normalize_environment_selection = function
  | J.Array items ->
      J.Array
        (List.filter_map
           (fun item ->
             match
               ( J.string_field "environmentId" item,
                 J.string_field "cwd" item )
             with
             | Some environment_id, Some cwd ->
                 let roots =
                   match J.find "runtimeWorkspaceRoots" item with
                   | Some (J.Array roots) ->
                       List.filter_map
                         (function J.String root -> Some root | _ -> None)
                         roots
                   | _ -> [ cwd ]
                 in
                 Some
                   (J.Object
                      [
                        ("environmentId", J.String environment_id);
                        ("cwd", J.String cwd);
                        ( "runtimeWorkspaceRoots",
                          J.Array
                            (List.map (fun root -> J.String root) roots) );
                      ])
             | _ -> None)
           items)
  | other -> other

(* Thread object in declaration order (thread_data.rs Thread).
   Loaded threads expose environments/canAcceptDirectInput;
   stored (notLoaded) threads carry null for both
   (thread_from_stored_thread).  [include_turns] false empties
   turns (thread/list, metadata reads). *)
let thread_json ~cli_version ?(include_turns = true)
    ?(stored = false) thread =
  (* stored projection (thread/list rows): environments are
     still reported for loaded threads, canAcceptDirectInput
     is null (thread_from_stored_thread) *)
  let environments =
    if not thread.loaded then J.Null
    else
      match thread.environment_selection with
      | Some selection -> selection
      | None ->
          J.Array
            [
              J.Object
                [
                  ("environmentId", J.String "local");
                  ("cwd", J.String thread.cwd);
                  ( "runtimeWorkspaceRoots",
                    J.Array
                      (List.map (fun root -> J.String root)
                         (effective_roots thread)) );
                ];
            ]
  in
  J.Object
    [
      ("id", J.String thread.id);
      ("environments", environments);
      ("extra", J.Null);
      ("sessionId", J.String thread.session_id);
      ("forkedFromId", J.opt_string thread.forked_from_id);
      ("attachedToThreadId", J.opt_string thread.attached_to_thread_id);
      ("parentThreadId", J.opt_string thread.parent_thread_id);
      ("preview", J.String thread.preview);
      ("ephemeral", J.Bool thread.ephemeral);
      ( "section",
        match thread.section_id with
        | Some section_id ->
            J.Object
              [
                ("id", J.String section_id);
                ( "name",
                  J.String
                    (Option.value thread.section_name ~default:"") );
                ( "appearance",
                  match thread.section_appearance with
                  | None -> J.Null
                  | Some (icon, color) ->
                      J.Object
                        [
                          ("icon", J.opt_string icon);
                          ("color", J.opt_string color);
                        ] );
              ]
        | None -> J.Null );
      ("sectionEnteredAt", J.Null);
      ("projectId", J.opt_string thread.project_id);
      ("historyMode", J.String thread.history_mode);
      ("modelProvider", J.String thread.model_provider);
      ( "model",
        J.opt_string
          (if stored || not thread.loaded then thread.stored_model
           else thread.model) );
      ("reasoningEffort", J.Null);
      ("createdAt", J.int thread.created_at);
      ("updatedAt", J.int thread.updated_at);
      ("recencyAt", J.int thread.recency_at);
      ("status", thread_status_json thread);
      ("path", J.opt_string thread.rollout_path);
      ("cwd", J.String thread.cwd);
      ("cliVersion", J.String cli_version);
      ("originator", J.opt_string thread.originator);
      ("source", thread_source_json thread);
      ( "canAcceptDirectInput",
        if thread.loaded && not stored then
          J.Bool
            (not
               (thread.subagent_thread_spawn
               && (thread.multi_agent_version = Some "v2"
                  || thread.multi_agent_version = Some "v3")))
        else J.Null );
      ("threadSource", J.opt_string thread.thread_source);
      ("agentNickname", J.Null);
      ("agentRole", J.Null);
      ("gitInfo", thread.git_info);
      ("name", J.opt_string thread.name);
      ( "daybreakEnabled",
        match thread.daybreak_enabled with
        | Some enabled -> J.Bool enabled
        | None -> J.Null );
      ("daybreakProgramPropagationEnrolled", J.Null);
      ( "turns",
        J.Array
          (if include_turns then
             List.map (turn_json ~view:Full) thread.turns
           else []) );
    ]

(* ThreadReadState JSON + receipt rotation.  A completed turn
   the client has not read marks firstUnread at that turn
   (thread_read_state.rs); thread/readState/update read clears
   it, unread marks threadStart. *)
let read_state_json thread =
  J.Object
    [
      ( "firstUnread",
        Option.value thread.read_first_unread ~default:J.Null );
      ("revision", J.String thread.read_revision);
    ]

let mark_unread_turn thread turn_id =
  thread.read_first_unread <-
    Some
      (J.Object
         [ ("type", J.String "turn"); ("turnId", J.String turn_id) ]);
  thread.read_revision <- uuid_v7 ()

let start_turn store thread ?client_turn_id ?root_turn_id ?(kind = "regular") input =
  let id = fresh_id store "turn" in
  let turn =
    {
      id;
      client_turn_id;
      (* rootTurnId defaults to the turn's own id for a fresh
         chain (turn_processor submission mapping) *)
      root_turn_id =
        (match root_turn_id with Some _ as r -> r | None -> Some id);
      ordinal = -1;
      end_ordinal = -1;
      status = In_progress;
      started_at = Some (now_seconds ());
      started_ms = Unix.gettimeofday () *. 1000.0;
      completed_at = None;
      duration_ms = None;
      items = [];
      error = None;
      input;
      kind;
    }
  in
  thread.turns <- thread.turns @ [ turn ];
  thread.active_turn_id <- Some turn.id;
  thread.updated_at <- now_seconds ();
  turn

let finish_turn thread (turn : turn) status =
  turn.status <- status;
  turn.completed_at <- Some (now_seconds ());
  turn.duration_ms <-
    Some
      (max 0
         (int_of_float (Unix.gettimeofday () *. 1000.0 -. turn.started_ms)));
  if thread.active_turn_id = Some turn.id then
    thread.active_turn_id <- None;
  thread.updated_at <- now_seconds ()

let find_turn thread turn_id =
  List.find_opt (fun (t : turn) -> t.id = turn_id) thread.turns

let active_turn thread =
  match thread.active_turn_id with
  | Some id -> find_turn thread id
  | None -> None

let goal_json thread_id (goal : goal) =
  J.Object
    [
      ("threadId", J.String thread_id);
      ("objective", J.String goal.objective);
      ("status", J.String goal.status);
      ( "tokenBudget",
        match goal.token_budget with Some n -> J.int n | None -> J.Null );
      ("tokensUsed", J.int goal.tokens_used);
      ("timeUsedSeconds", J.int goal.time_used_seconds);
      ("createdAt", J.int goal.created_at);
      ("updatedAt", J.int goal.updated_at);
    ]

(* Preview = first user text input, truncated like upstream
   thread preview derivation (thread_summary.rs). *)
let preview_of_input input =
  match input with
  | J.Array items ->
      List.find_map
        (fun item ->
          match J.string_field "type" item with
          | Some "text" -> J.string_field "text" item
          | _ -> None)
        items
      |> Option.value ~default:""
  | _ -> ""

(* ---------- rollout persistence wiring (deep round) ----------
   Upstream: rollout/src/lib.rs (SESSIONS_SUBDIR="sessions",
   ARCHIVED_SESSIONS_SUBDIR="archived_sessions", layout
   sessions/YYYY/MM/DD/rollout-YYYY-MM-DDThh-mm-ss-<uuid>.jsonl),
   history/src/lib.rs (RolloutLine {timestamp, ordinal?, flattened
   RolloutItem}, 13 item classes), history/src/rollout_payload.rs
   (#[serde(tag="type", rename_all="snake_case")] wire: each line
   is {"timestamp":...,"type":...,"payload":...} with ordinal
   omitted when None), rollout/src/session_index.rs
   (session_index.jsonl, latest entry wins), CONTRACT section 5.
   Reuse note: ococ session persistence carries opencode shapes
   (lion criterion: rewrite); only the append-JSONL shape is
   shared.  SQLite projection stays an explicit error upstream
   of this layer (OCCX-009), never a silent drop. *)

let sessions_subdir = "sessions"
let archived_sessions_subdir = "archived_sessions"
let session_index_file_name = "session_index.jsonl"

(* The 13 RolloutItem classes, wire tags verbatim (snake_case). *)
let rollout_item_tags =
  [
    "session_meta";
    "dynamic_tools_updated";
    "response_item";
    "inter_agent_communication";
    "inter_agent_communication_metadata";
    "compacted";
    "turn_context";
    "token_usage_record";
    "world_state";
    "retained_context";
    "security_risk_score";
    "event_msg";
    "realtime_item";
  ]

let is_rollout_item_tag tag = List.mem tag rollout_item_tags

(* UTC civil date from epoch seconds (Howard Hinnant's algorithm);
   rollout paths/timestamps are UTC upstream. *)
let civil_of_epoch epoch =
  let days = epoch / 86400 and secs = epoch mod 86400 in
  let secs = if secs < 0 then secs + 86400 else secs in
  let days = if epoch < 0 && epoch mod 86400 <> 0 then days - 1 else days in
  let z = days + 719468 in
  let era = (if z >= 0 then z else z - 146096) / 146097 in
  let doe = z - (era * 146097) in
  let yoe = (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365 in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = (5 * doy + 2) / 153 in
  let d = doy - ((153 * mp + 2) / 5) + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  let y = if m <= 2 then y + 1 else y in
  (y, m, d, secs / 3600, secs mod 3600 / 60, secs mod 60)

(* Inverse of civil_of_epoch for RFC3339 timestamps
   (YYYY-MM-DDThh:mm:ss[.fff]Z); None on shape mismatch. *)
let epoch_of_rfc3339 text =
  let int_at start len =
    int_of_string_opt (String.sub text start len)
  in
  if
    String.length text < 20
    || text.[4] <> '-' || text.[7] <> '-' || text.[10] <> 'T'
    || text.[13] <> ':' || text.[16] <> ':'
  then None
  else
    match
      ( int_at 0 4, int_at 5 2, int_at 8 2, int_at 11 2,
        int_at 14 2, int_at 17 2 )
    with
    | Some y, Some m, Some d, Some hh, Some mm, Some ss ->
        let y = if m <= 2 then y - 1 else y in
        let era = (if y >= 0 then y else y - 399) / 400 in
        let yoe = y - (era * 400) in
        let mp = if m > 2 then m - 3 else m + 9 in
        let doy = ((153 * mp + 2) / 5) + d - 1 in
        let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
        let days = (era * 146097) + doe - 719468 in
        Some ((days * 86400) + (hh * 3600) + (mm * 60) + ss)
    | _ -> None

let rfc3339_of_epoch epoch =
  let y, m, d, hh, mm, ss = civil_of_epoch epoch in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" y m d hh mm ss

(* Filename timestamp shape: YYYY-MM-DDThh-mm-ss (dashes, local
   upstream; UTC here, same shape). *)
let rollout_file_timestamp epoch =
  let y, m, d, hh, mm, ss = civil_of_epoch epoch in
  Printf.sprintf "%04d-%02d-%02dT%02d-%02d-%02d" y m d hh mm ss

let rollout_dir ~codex_home ~archived epoch =
  let y, m, d, _, _, _ = civil_of_epoch epoch in
  if archived then Filename.concat codex_home archived_sessions_subdir
  else
    Filename.concat codex_home
      (Printf.sprintf "%s/%04d/%02d/%02d" sessions_subdir y m d)

let rollout_path ~codex_home ~archived ~thread_id epoch =
  Filename.concat
    (rollout_dir ~codex_home ~archived epoch)
    (Printf.sprintf "rollout-%s-%s.jsonl" (rollout_file_timestamp epoch)
       thread_id)

let rec mkdir_p_rollout path =
  if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
    mkdir_p_rollout (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

(* RolloutLine encode: {"timestamp":...,"ordinal":...,"type":...,
   "payload":...}; ordinal omitted when None
   (skip_serializing_if). *)
let rollout_line_json ~timestamp ?ordinal ~tag payload =
  let fields = [ ("timestamp", J.String timestamp) ] in
  let fields =
    match ordinal with
    | Some n -> fields @ [ ("ordinal", J.int n) ]
    | None -> fields
  in
  J.Object (fields @ [ ("type", J.String tag); ("payload", payload) ])

type rollout_line = {
  timestamp : string;
  ordinal : int option;
  tag : string;
  payload : J.t;
}

let rollout_line_of_json json : (rollout_line, string) result =
  match (J.string_field "timestamp" json, J.string_field "type" json) with
  | Some timestamp, Some tag ->
      if not (is_rollout_item_tag tag) then
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of %s" tag
             (String.concat ", "
                (List.map (fun t -> "`" ^ t ^ "`") rollout_item_tags)))
      else
        Ok
          {
            timestamp;
            ordinal =
              (match J.find "ordinal" json with
              | Some v -> J.as_int v
              | None -> None);
            tag;
            payload =
              Option.value (J.find "payload" json) ~default:J.Null;
          }
  | None, _ -> Error "missing field `timestamp`"
  | _, None -> Error "missing field `type`"

let append_rollout_line path line =
  mkdir_p_rollout (Filename.dirname path);
  let oc =
    Unix.openfile path
      [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_APPEND ]
      0o644
    |> Unix.out_channel_of_descr
  in
  output_string oc (J.to_string line);
  output_char oc '\n';
  close_out oc

(* SessionMeta payload (protocol.rs SessionMeta, flattened into
   SessionMetaLine with optional git): account-scoped fields are
   skip_serializing_if false/None, so only present fields are
   written; session_id equals the root thread id. *)
let session_meta_payload ~thread ~cli_version ~originator =
  let fields =
    [
      ("session_id", J.String thread.session_id);
      ("id", J.String thread.id);
      ("timestamp", J.String (rfc3339_of_epoch thread.created_at));
      ("cwd", J.String thread.cwd);
      ("originator", J.String originator);
      ("cli_version", J.String cli_version);
      ("source", thread.source);
      ("history_mode", J.String thread.history_mode);
      ("model_provider", J.String thread.model_provider);
    ]
  in
  let fields =
    match thread.forked_from_id with
    | Some id -> fields @ [ ("forked_from_id", J.String id) ]
    | None -> fields
  in
  let fields =
    match thread.attached_to_thread_id with
    | Some _ -> fields @ [ ("attached_thread", J.Bool true) ]
    | None -> fields
  in
  let fields =
    match thread.thread_source with
    | Some source -> fields @ [ ("thread_source", J.String source) ]
    | None -> fields
  in
  let fields =
    match thread.parent_thread_id with
    | Some id -> fields @ [ ("parent_thread_id", J.String id) ]
    | None -> fields
  in
  let fields =
    match thread.runtime_workspace_roots with
    | Some roots ->
        fields
        @ [
            ( "runtime_workspace_roots",
              J.Array (List.map (fun root -> J.String root) roots) );
          ]
    | None -> fields
  in
  let fields =
    match thread.daybreak_enabled with
    | Some enabled -> fields @ [ ("daybreak_enabled", J.Bool enabled) ]
    | None -> fields
  in
  let fields =
    match thread.multi_agent_version with
    | Some version -> fields @ [ ("multi_agent_version", J.String version) ]
    | None -> fields
  in
  J.Object fields

(* The rollout path a thread will materialize at; thread/start
   reports it in Thread.path before the file exists (fresh
   threads have no rollout until their first turn). *)
let rollout_path_for ~codex_home thread =
  if thread.ephemeral then None
  else
    Some
      (rollout_path ~codex_home ~archived:thread.archived
         ~thread_id:thread.id thread.created_at)


(* ---------- SQLite projection (state_5 / thread_history_1) ----------

   Upstream thread-store projects every materialized thread into
   state_5.sqlite [threads] and finished turns/items into
   thread_history_1.sqlite [thread_turns]/[thread_items]
   (state/src/runtime + thread-store projection).  The DB files
   and migrations are created by the state runtime at startup;
   here we only upsert rows when the DB already exists (never
   create a schema-less file).  Execution shape mirrors ococ
   lib/sqlite_store.ml: sqlite3 CLI child, SQL on stdin,
   failures ignored (projection is rebuildable from rollout).
   Column set is the intersection of the oracle alpha.9 schema
   and the source schema (source-new columns keep defaults). *)

let sql_quote value =
  "'" ^ String.concat "''" (String.split_on_char '\'' value) ^ "'"

let sql_opt_string = function
  | Some value -> sql_quote value
  | None -> "NULL"

let sql_opt_int = function
  | Some value -> string_of_int value
  | None -> "NULL"

let run_sqlite_projection db_path sql =
  if Sys.file_exists db_path then
    try
      let ic, oc, ec =
        Unix.open_process_args_full "sqlite3"
          [| "sqlite3"; "-batch"; db_path |]
          (Unix.environment ())
      in
      output_string oc sql;
      close_out oc;
      (try
         while true do
           ignore (input_line ic)
         done
       with End_of_file -> ());
      (try
         while true do
           ignore (input_line ec)
         done
       with End_of_file -> ());
      ignore (Unix.close_process_full (ic, oc, ec))
    with Unix.Unix_error _ | Sys_error _ -> ()

let first_user_text thread =
  let text_of_item item =
    if J.string_field "type" item = Some "userMessage" then
      match J.find "content" item with
      | Some (J.Array parts) ->
          List.find_map
            (fun part ->
              if J.string_field "type" part = Some "text" then
                J.string_field "text" part
              else None)
            parts
      | _ -> None
    else None
  in
  List.find_map
    (fun (turn : turn) -> List.find_map text_of_item turn.items)
    thread.turns

let approval_mode_of thread =
  match thread.approval_policy with
  | J.String mode -> mode
  | J.Object _ as policy ->
      Option.value (J.string_field "type" policy) ~default:"on-request"
  | _ -> "on-request"

(* state_5.threads.sandbox_policy stores the tagged
   PermissionProfile (protocol/src/models.rs), not the legacy
   SandboxPolicy wire shape: workspace-write materializes
   :workspace_roots against cwd plus the protected subpaths
   (.git/.agents/.codex/.aws read, missing_path_behavior skip). *)
let managed_sandbox_policy_json thread =
  let special kind access =
    J.Object
      [
        ( "path",
          J.Object
            [
              ("type", J.String "special");
              ("value", J.Object [ ("kind", J.String kind) ]);
            ] );
        ("access", J.String access);
      ]
  in
  let path_entry path access skip =
    J.Object
      ([
         ( "path",
           J.Object
             [ ("type", J.String "path"); ("path", J.String path) ] );
         ("access", J.String access);
       ]
      @
      if skip then
        [ ("missing_path_behavior", J.String "skip") ]
      else [])
  in
  let managed entries network =
    J.Object
      [
        ("type", J.String "managed");
        ( "file_system",
          J.Object
            [
              ("type", J.String "restricted");
              ("entries", J.Array entries);
            ] );
        ("network", J.String network);
      ]
  in
  let network =
    if J.bool_field "networkAccess" thread.sandbox_policy = Some true
    then "enabled"
    else "restricted"
  in
  match J.string_field "type" thread.sandbox_policy with
  | Some "dangerFullAccess" ->
      J.Object [ ("type", J.String "disabled") ]
  | Some "externalSandbox" ->
      J.Object
        [ ("type", J.String "external"); ("network", J.String network) ]
  | Some "readOnly" -> managed [ special "root" "read" ] network
  | _ ->
      let exclude_tmpdir =
        J.bool_field "excludeTmpdirEnvVar" thread.sandbox_policy
        = Some true
      in
      let exclude_slash_tmp =
        J.bool_field "excludeSlashTmp" thread.sandbox_policy = Some true
      in
      let writable_roots =
        match J.find "writableRoots" thread.sandbox_policy with
        | Some (J.Array items) ->
            List.filter_map
              (function J.String root -> Some root | _ -> None)
              items
        | _ -> []
      in
      let entries =
        [ special "root" "read"; path_entry thread.cwd "write" false ]
        @ List.map (fun root -> path_entry root "write" false)
            writable_roots
        @ (if exclude_slash_tmp then []
           else [ special "slash_tmp" "write" ])
        @ (if exclude_tmpdir then [] else [ special "tmpdir" "write" ])
        @ List.map
            (fun sub ->
              path_entry (Filename.concat thread.cwd sub) "read" true)
            [ ".git"; ".agents"; ".codex"; ".aws" ]
      in
      managed entries network

let project_thread_sql ~cli_version thread =
  (* fork rows project empty preview/title/first_user_message
     until the fork's own first turn (thread summary is not
     inherited from copied history) *)
  let preview = thread.preview in
  let first_user = preview in
  let title = preview in
  let now = now_seconds () in
  Printf.sprintf
    "INSERT INTO threads (id, rollout_path, created_at, updated_at, \
     source, model_provider, cwd, title, sandbox_policy, \
     approval_mode, tokens_used, has_user_event, archived, \
     archived_at, cli_version, first_user_message, memory_mode, \
     model, preview, recency_at, recency_at_ms, history_mode, \
     name, originator) VALUES (%s, %s, %d, %d, 'vscode', %s, %s, \
     %s, %s, %s, %d, 0, %d, %s, %s, %s, %s, %s, %s, %d, %d, %s, \
     %s, %s) ON CONFLICT(id) DO UPDATE SET rollout_path = \
     excluded.rollout_path, updated_at = excluded.updated_at, \
     title = excluded.title, sandbox_policy = \
     excluded.sandbox_policy, approval_mode = \
     excluded.approval_mode, tokens_used = excluded.tokens_used,
     archived = excluded.archived, \
     archived_at = excluded.archived_at, cli_version = \
     excluded.cli_version, first_user_message = \
     excluded.first_user_message, memory_mode = \
     excluded.memory_mode, model = excluded.model, preview = \
     excluded.preview, recency_at = excluded.recency_at, \
     recency_at_ms = excluded.recency_at_ms, history_mode = \
     excluded.history_mode, name = excluded.name, originator = \
     excluded.originator;\n"
    (sql_quote thread.id)
    (sql_quote (Option.value thread.rollout_path ~default:""))
    thread.created_at thread.updated_at
    (sql_quote thread.model_provider) (sql_quote thread.cwd)
    (sql_quote title)
    (sql_quote (J.to_string (managed_sandbox_policy_json thread)))
    (sql_quote (approval_mode_of thread)) thread.tokens_used
    (if thread.archived then 1 else 0)
    (if thread.archived then string_of_int now else "NULL")
    (sql_quote cli_version) (sql_quote first_user)
    (sql_quote thread.memory_mode) (sql_opt_string thread.stored_model)
    (sql_quote preview) thread.recency_at
    (thread.recency_at * 1000)
    (sql_quote thread.history_mode) (sql_opt_string thread.name)
    (sql_opt_string thread.originator)

let project_history_sql thread =
  let buf = Buffer.create 1024 in
  (* only turns persisted to this thread's own rollout project;
     a fork's copied history stays unprojected until its own
     turns persist *)
  let persisted =
    List.filteri
      (fun index _ ->
        index >= thread.inherited_turns
        && index < thread.persisted_turns)
      thread.turns
  in
  List.iter
    (fun (turn : turn) ->
      if turn.status <> In_progress then begin
        let item_id item = J.string_field "id" item in
        let first_user_item_id =
          List.find_map
            (fun item ->
              if J.string_field "type" item = Some "userMessage" then
                item_id item
              else None)
            turn.items
        in
        let final_agent_item_id =
          List.fold_left
            (fun acc item ->
              if J.string_field "type" item = Some "agentMessage" then
                item_id item
              else acc)
            None turn.items
        in
        Buffer.add_string buf
          (Printf.sprintf
             "INSERT INTO thread_turns (thread_id, turn_id, \
              rollout_ordinal, status, error_json, started_at, \
              completed_at, duration_ms, first_user_item_id, \
              final_agent_item_id, root_turn_id) VALUES (%s, %s, \
              %d, %s, %s, %s, %s, %s, %s, %s, %s) ON \
              CONFLICT(thread_id, turn_id) DO UPDATE SET \
              rollout_ordinal = excluded.rollout_ordinal, status = \
              excluded.status, error_json = excluded.error_json, \
              started_at = excluded.started_at, completed_at = \
              excluded.completed_at, duration_ms = \
              excluded.duration_ms, first_user_item_id = \
              excluded.first_user_item_id, final_agent_item_id = \
              excluded.final_agent_item_id, root_turn_id = \
              excluded.root_turn_id;\n"
             (sql_quote thread.id) (sql_quote turn.id) turn.ordinal
             (sql_quote (turn_status_string turn.status))
             (sql_opt_string (Option.map J.to_string turn.error))
             (sql_opt_int turn.started_at)
             (sql_opt_int turn.completed_at)
             (sql_opt_int turn.duration_ms)
             (sql_opt_string first_user_item_id)
             (sql_opt_string final_agent_item_id)
             (sql_opt_string
                (match turn.root_turn_id with
                 | Some _ as root -> root
                 | None -> Some turn.id)));
        List.iteri
          (fun index item ->
            match item_id item with
            | None -> ()
            | Some id ->
                let item_json =
                  match item with
                  | J.Object fields ->
                      J.Object
                        (List.filter
                           (fun (key, _) ->
                             key <> "moderation"
                             && key <> "fileEnvironment")
                           fields)
                  | other -> other
                in
                let ordinal = turn.ordinal + 1 + index in
                let ms = int_of_float turn.started_ms in
                Buffer.add_string buf
                  (Printf.sprintf
                     "INSERT INTO thread_items (thread_id, turn_id, \
                      item_id, rollout_ordinal, created_at_ms, \
                      item_json, item_type, updated_at_ordinal, \
                      started_at_ms, completed_at_ms) VALUES (%s, \
                      %s, %s, %d, %d, %s, %s, %d, %d, %d) ON \
                      CONFLICT(thread_id, turn_id, item_id) DO UPDATE SET \
                      rollout_ordinal = excluded.rollout_ordinal, \
                      item_json = excluded.item_json, item_type = \
                      excluded.item_type, updated_at_ordinal = \
                      excluded.updated_at_ordinal;\n"
                     (sql_quote thread.id) (sql_quote turn.id)
                     (sql_quote id) ordinal ms
                     (sql_quote (J.to_string item_json))
                     (sql_quote
                        (Option.value (J.string_field "type" item)
                           ~default:""))
                     ordinal ms ms))
          turn.items
      end)
    persisted;
  Buffer.contents buf

let project_thread_to_sqlite ~codex_home ~cli_version thread =
  if not thread.ephemeral then begin
    run_sqlite_projection
      (Filename.concat codex_home "state_5.sqlite")
      ("BEGIN;\n" ^ project_thread_sql ~cli_version thread ^ "COMMIT;\n");
    run_sqlite_projection
      (Filename.concat codex_home "thread_history_1.sqlite")
      ("BEGIN;\n" ^ project_history_sql thread ^ "COMMIT;\n")
  end

(* thread/delete projection: remove the state/history rows
   (local thread store delete_threads). *)
let delete_thread_projection ~codex_home thread =
  if not thread.ephemeral then begin
    run_sqlite_projection
      (Filename.concat codex_home "state_5.sqlite")
      (Printf.sprintf "DELETE FROM threads WHERE id = %s;\n"
         (sql_quote thread.id));
    run_sqlite_projection
      (Filename.concat codex_home "thread_history_1.sqlite")
      (Printf.sprintf
         "DELETE FROM thread_items WHERE thread_id = %s;\n\
          DELETE FROM thread_turns WHERE thread_id = %s;\n"
         (sql_quote thread.id) (sql_quote thread.id))
  end

(* thread/delete removes the rollout file(s) with the
   projection (unit round 34): leaving the file behind let
   thread/read resurrect a deleted thread from disk.
   find_rollout_path is defined below, so scan the two
   rollout roots by the same suffix rule here. *)
let delete_rollout_files ~codex_home thread =
  let remove path =
    try Sys.remove path with Sys_error _ -> ()
  in
  (match thread.rollout_path with
  | Some path -> remove path
  | None -> ());
  let suffix = "-" ^ thread.id ^ ".jsonl" in
  let has_suffix name =
    let n = String.length name and m = String.length suffix in
    n >= m && String.sub name (n - m) m = suffix
    && String.length name > 8
    && String.sub name 0 8 = "rollout-"
  in
  let rec walk dir depth =
    if depth <= 4 then
      match Sys.readdir dir with
      | exception Sys_error _ -> ()
      | names ->
          Array.iter
            (fun name ->
              let full = Filename.concat dir name in
              if has_suffix name then remove full
              else if
                try Sys.is_directory full with Sys_error _ -> false
              then walk full (depth + 1))
            names
  in
  walk (Filename.concat codex_home sessions_subdir) 0;
  walk (Filename.concat codex_home archived_sessions_subdir) 0

(* Persist finished turns incrementally: session_meta first
   (ordinal 0), then per turn turn_started (its HistoryCursor
   ordinal) + response_item lines + terminal event_msg.
   Already-persisted turns are never re-appended.  Ephemeral
   threads are never persisted upstream. *)
let persist_thread ~codex_home ~cli_version ~originator thread =
  if thread.ephemeral then None
  else
    let path =
      match thread.rollout_path with
      | Some path -> path
      | None ->
          let path =
            rollout_path ~codex_home ~archived:thread.archived
              ~thread_id:thread.id thread.created_at
          in
          thread.rollout_path <- Some path;
          path
    in
    let emit tag payload =
      let ordinal = thread.next_rollout_ordinal in
      append_rollout_line path
        (rollout_line_json
           ~timestamp:(rfc3339_of_epoch (now_seconds ()))
           ~ordinal ~tag payload);
      thread.next_rollout_ordinal <- ordinal + 1;
      ordinal
    in
    if not (Sys.file_exists path) then
      ignore
        (emit "session_meta"
           (session_meta_payload ~thread ~cli_version ~originator));
    let rec persist_from index = function
      | [] -> ()
      | (turn : turn) :: rest ->
          if index < thread.persisted_turns then
            persist_from (index + 1) rest
          else if index < thread.inherited_turns then
            persist_from (index + 1) rest
          else if turn.status = In_progress then ()
          else begin
            turn.ordinal <-
              emit "event_msg"
                (J.Object
                   [
                     ("type", J.String "turn_started");
                     ("turn_id", J.String turn.id);
                     ( "started_at",
                       match turn.started_at with
                       | Some n -> J.int n
                       | None -> J.Null );
                   ]);
            List.iter
              (fun item -> ignore (emit "response_item" item))
              turn.items;
            turn.end_ordinal <-
              emit "event_msg"
                (J.Object
                   [
                     ( "type",
                        J.String
                          (match turn.status with
                          | Completed -> "turn_complete"
                          | Interrupted -> "turn_aborted"
                          | Failed -> "error"
                          | In_progress -> "turn_started") );
                      ("turn_id", J.String turn.id);
                      ( "completed_at",
                        match turn.completed_at with
                        | Some n -> J.int n
                        | None -> J.Null );
                      ( "duration_ms",
                        match turn.duration_ms with
                        | Some n -> J.int n
                        | None -> J.Null );
                    ]);
            thread.persisted_turns <- index + 1;
            persist_from (index + 1) rest
          end
    in
    persist_from 0 thread.turns;
    if thread.persisted_turns > 0 then begin
      thread.stored_model <- thread.model;
      thread.list_turns_unsupported <- false
    end;
    project_thread_to_sqlite ~codex_home ~cli_version thread;
    Some path

(* Archive/unarchive move the rollout between sessions/ and
   archived_sessions/ (thread_processor archive subtree). *)
let move_rollout ~codex_home (thread : thread) ~archived =
  (* archive/unarchive stamp updated_at (state DB row update);
     archive also recency_at, unarchive leaves recency
     (oracle probe, entry 656).  Archiving materializes the
     paginated projection, clearing the list_turns gate. *)
  thread.updated_at <- now_seconds ();
  if archived then begin
    thread.recency_at <- thread.updated_at;
    thread.list_turns_unsupported <- false
  end;
  let project_moved () =
    if not thread.ephemeral then
      run_sqlite_projection
        (Filename.concat codex_home "state_5.sqlite")
        (Printf.sprintf
           "UPDATE threads SET archived = %d, archived_at = %s,             rollout_path = %s, updated_at = %d WHERE id = %s;\n"
           (if archived then 1 else 0)
           (if archived then string_of_int (now_seconds ())
            else "NULL")
           (sql_quote (Option.value thread.rollout_path ~default:""))
           thread.updated_at (sql_quote thread.id))
  in
  match thread.rollout_path with
  | Some old_path when Sys.file_exists old_path ->
      let new_path =
        rollout_path ~codex_home ~archived ~thread_id:thread.id
          thread.created_at
      in
      if new_path <> old_path then begin
        mkdir_p_rollout (Filename.dirname new_path);
        (try Sys.rename old_path new_path with Sys_error _ -> ());
        thread.rollout_path <- Some new_path
      end
  | _ ->
      thread.rollout_path <-
        (if thread.ephemeral then None
         else
           Some
             (rollout_path ~codex_home ~archived
                ~thread_id:thread.id thread.created_at));
  project_moved ()

(* Read a rollout file back: undecodable lines are skipped like
   upstream's tolerant reader, unknown tags are an error only
   when they decode as a line with a bad type (forward-compat:
   counted in [skipped]). *)
let read_rollout_lines path : (rollout_line list * int, string) result =
  match open_in_bin path with
  | exception Sys_error message -> Error message
  | ic ->
      let lines = ref [] and skipped = ref 0 in
      (try
         while true do
           let raw = input_line ic in
           if String.trim raw <> "" then
             match J.parse raw with
             | Ok json -> (
                 match rollout_line_of_json json with
                 | Ok line -> lines := line :: !lines
                 | Error _ -> incr skipped)
             | Error _ -> incr skipped
         done
       with End_of_file -> ());
      close_in ic;
      Ok (List.rev !lines, !skipped)

(* Resume-from-disk: rebuild a thread record from rollout lines.
   session_meta supplies identity/cwd/provider; event_msg
   turn_started/turn_complete/turn_aborted/error supply turn
   boundaries; response_item payloads attach to the open turn.
   Full history projection is thread_history (codex_appserver_permissions_history_account_semantics.ml). *)
let thread_of_rollout_lines lines : (thread, string) result =
  let meta =
    List.find_opt (fun line -> line.tag = "session_meta") lines
  in
  match meta with
  | None -> Error "rollout has no session_meta line"
  | Some meta -> (
      let payload = meta.payload in
      match J.string_field "id" payload with
      | None -> Error "missing field `id`"
      | Some id ->
          let thread =
            {
              id;
              session_id =
                Option.value (J.string_field "session_id" payload)
                  ~default:id;
              name = None;
              model = J.string_field "model" payload;
              model_provider =
                Option.value (J.string_field "model_provider" payload)
                  ~default:"openai";
              cwd =
                Option.value (J.string_field "cwd" payload) ~default:"";
              ephemeral = false;
              created_at =
                Option.value
                  (Option.bind (J.string_field "timestamp" payload)
                     epoch_of_rfc3339)
                  ~default:(now_seconds ());
              updated_at = now_seconds ();
              archived = false;
              preview = "";
              turns = [];
              active_turn_id = None;
              goal = None;
              queue = [];
              attachments = [];
              section_id = None;
              section_name = None;
              section_appearance = None;
              project_id = None;
              metadata = [];
              settings = None;
              memory_mode = "enabled";
              elicitation_count = 0;
              subscribed = false;
              forked_from_id = J.string_field "forked_from_id" payload;
              parent_thread_id =
                J.string_field "parent_thread_id" payload;
              approval_policy = J.String "on-request";
              approvals_reviewer = "user";
              sandbox_policy = default_sandbox_policy;
              active_permission_profile = J.Null;
              reasoning_effort = None;
              disabled_plugin_ids = [];
              history_mode =
                Option.value (J.string_field "history_mode" payload)
                  ~default:"legacy";
              originator = J.string_field "originator" payload;
              loaded = false;
              rollout_path = None;
              next_rollout_ordinal = 0;
              persisted_turns = 0;
              stored_model = J.string_field "model" payload;
              list_turns_unsupported = false;
              recency_at = now_seconds ();
              read_first_unread = None;
              read_revision = "initial:" ^ id;
              git_info = J.Null;
              daybreak_enabled =
                J.bool_field "daybreak_enabled" payload;
              tokens_used = 0;
      last_token_usage = None;
              inherited_turns = 0;
              isolated = false;
              subagent_thread_spawn =
                (match J.find "source" payload with
                | Some source -> (
                    (* stored wire is lowercase/snake
                       ({"subagent":{"thread_spawn":...}});
                       accept the app-server camel shape too *)
                    let sub =
                      match J.find "subagent" source with
                      | Some _ as found -> found
                      | None -> J.find "subAgent" source
                    in
                    match sub with
                    | Some sub ->
                        J.find "thread_spawn" sub <> None
                        || J.find "threadSpawn" sub <> None
                    | None -> false)
                | None -> false);
              multi_agent_version =
                J.string_field "multi_agent_version" payload;
              source =
                (match J.find "source" payload with
                | Some (J.Object [ ("subAgent", sub) ]) ->
                    (* normalize app-server camel shape to the
                       stored wire *)
                    let sub =
                      match sub with
                      | J.Object [ ("threadSpawn", payload) ] ->
                          J.Object [ ("thread_spawn", payload) ]
                      | other -> other
                    in
                    J.Object [ ("subagent", sub) ]
                | Some source -> source
                | None -> J.String "vscode");
              runtime_workspace_roots =
                (match J.find "runtime_workspace_roots" payload with
                | Some (J.Array items) ->
                    Some
                      (List.filter_map
                         (function J.String root -> Some root | _ -> None)
                         items)
                | _ -> None);
              saved_roots_cwd =
                (match J.find "runtime_workspace_roots" payload with
                | Some (J.Array _) -> J.string_field "cwd" payload
                | _ -> None);
              environment_selection = None;
              attached_to_thread_id =
                (if J.bool_field "attached_thread" payload = Some true
                 then J.string_field "forked_from_id" payload
                 else None);
              thread_source =
                J.string_field "thread_source" payload;
            }
          in
          let current = ref None in
          List.iter
            (fun line ->
              match line.tag with
              | "event_msg" -> (
                  match J.string_field "type" line.payload with
                  | Some "turn_started" ->
                      let turn =
                        {
                          id =
                            Option.value
                              (J.string_field "turn_id" line.payload)
                              ~default:"";
                          client_turn_id = None;
                          root_turn_id =
                            J.string_field "turn_id" line.payload;
                          ordinal =
                            Option.value line.ordinal ~default:(-1);
                          end_ordinal = -1;
                          status = In_progress;
                          started_at =
                            (match J.find "started_at" line.payload with
                            | Some v -> J.as_int v
                            | None -> None);
                          started_ms = 0.0;
                          completed_at = None;
                          duration_ms = None;
                          items = [];
                          error = None;
                          input = J.Array [];
                          kind = "regular";
                        }
                      in
                      thread.turns <- thread.turns @ [ turn ];
                      current := Some turn
                  | Some ("turn_complete" | "turn_aborted" | "error") -> (
                      match !current with
                      | Some turn ->
                          turn.end_ordinal <-
                            Option.value line.ordinal ~default:(-1);
                          turn.status <-
                            (match J.string_field "type" line.payload with
                            | Some "turn_complete" -> Completed
                            | Some "turn_aborted" -> Interrupted
                            | _ -> Failed);
                          turn.completed_at <-
                            (match J.find "completed_at" line.payload with
                            | Some v -> J.as_int v
                            | None -> None);
                          turn.duration_ms <-
                            (match J.find "duration_ms" line.payload with
                            | Some v -> J.as_int v
                            | None -> None);
                          current := None
                      | None -> ())
                  | _ -> ())
              | "response_item" -> (
                  match !current with
                  | Some turn ->
                      turn.items <- turn.items @ [ line.payload ]
                  | None -> ())
              | _ -> ())
            lines;
          (* preview_from_rollout_items: first user message
             text inside a turn, else goal objective (goal
             preview).  History-instantiated response_items sit
             outside any turn and leave the stored preview
             empty (oracle history-resume read/list). *)
          thread.preview <-
            (match
               let in_turn = ref false in
               List.find_map
                 (fun line ->
                   (match (line.tag, J.string_field "type" line.payload) with
                   | "event_msg", Some "turn_started" ->
                       in_turn := true
                   | "event_msg", Some ("turn_complete" | "turn_aborted" | "error") ->
                       in_turn := false
                   | _ -> ());
                   if line.tag = "response_item" && not !in_turn
                   then None
                   else
                   match line.tag with
                   | "response_item" -> (
                       let payload = line.payload in
                       if
                         J.string_field "type" payload
                         = Some "message"
                         && J.string_field "role" payload
                            = Some "user"
                       then
                         match J.find "content" payload with
                         | Some (J.Array parts) ->
                             List.find_map
                               (fun part ->
                                 J.string_field "text" part)
                               parts
                         | _ -> None
                       else if
                         J.string_field "type" payload
                         = Some "userMessage"
                       then
                         match J.find "content" payload with
                         | Some (J.Array parts) ->
                             List.find_map
                               (fun part ->
                                 J.string_field "text" part)
                               parts
                         | _ -> None
                       else None)
                   | "event_msg" -> (
                       match J.string_field "type" line.payload with
                       | Some "user_message" ->
                           J.string_field "message" line.payload
                       | Some "thread_goal_updated" -> (
                           match J.find "goal" line.payload with
                           | Some goal ->
                               J.string_field "objective" goal
                           | None -> None)
                       | _ -> None)
                   | _ -> None)
                 lines
             with
            | Some text -> text
            | None -> thread.preview);
          (* goal snapshot from the last thread_goal_updated
             event_msg (goal/set appends it; cold resume and
             goal/get restore from it) *)
          List.iter
            (fun line ->
              match (line.tag, J.string_field "type" line.payload) with
              | "event_msg", Some "thread_goal_updated" -> (
                  match J.find "goal" line.payload with
                  | Some goal ->
                      thread.goal <-
                        Some
                          {
                            objective =
                              Option.value
                                (J.string_field "objective" goal)
                                ~default:"";
                            status =
                              Option.value
                                (J.string_field "status" goal)
                                ~default:"active";
                            token_budget =
                              (match J.find "tokenBudget" goal with
                              | Some v -> J.as_int v
                              | None -> None);
                            tokens_used =
                              Option.value
                                (match J.find "tokensUsed" goal with
                                | Some v -> J.as_int v
                                | None -> None)
                                ~default:0;
                            time_used_seconds =
                              Option.value
                                (match
                                   J.find "timeUsedSeconds" goal
                                 with
                                | Some v -> J.as_int v
                                | None -> None)
                                ~default:0;
                            created_at =
                              Option.value
                                (match J.find "createdAt" goal with
                                | Some v -> J.as_int v
                                | None -> None)
                                ~default:thread.created_at;
                            updated_at =
                              Option.value
                                (match J.find "updatedAt" goal with
                                | Some v -> J.as_int v
                                | None -> None)
                                ~default:thread.created_at;
                          }
                  | None -> ())
              | "event_msg", Some "thread_goal_cleared" ->
                  thread.goal <- None
              | "event_msg", Some "thread_settings_applied" -> (
                  match J.find "thread_settings" line.payload with
                  | Some settings ->
                      (match J.string_field "model" settings with
                      | Some model ->
                          thread.model <- Some model;
                          thread.stored_model <- Some model
                      | None -> ());
                      (match
                         J.string_field "model_provider_id" settings
                       with
                      | Some provider ->
                          thread.model_provider <- provider
                      | None -> ());
                      (match
                         J.string_field "reasoning_effort" settings
                       with
                      | Some effort ->
                          thread.reasoning_effort <- Some effort
                      | None -> ());
                      (match
                         J.find "active_permission_profile" settings
                       with
                      | Some (J.Object _ as profile) ->
                          thread.active_permission_profile <- profile
                      | _ -> ());
                      (* saved disabled-plugin list restores from
                         the settings snapshot when present
                         (unit round 23) *)
                      (match
                         J.find "disabled_plugin_ids" settings
                       with
                      | Some (J.Array items) ->
                          thread.disabled_plugin_ids <-
                            List.filter_map
                              (function
                                | J.String id -> Some id | _ -> None)
                              items
                      | _ -> ());
                      (* owned settings snapshot: cwd + roots
                         restore together; a snapshot without
                         roots does not resurrect session_meta
                         roots (542) *)
                      (match J.string_field "cwd" settings with
                      | Some cwd -> thread.cwd <- cwd
                      | None -> ());
                      (match
                         J.find "runtime_workspace_roots" settings
                       with
                      | Some (J.Array items) ->
                          thread.runtime_workspace_roots <-
                            Some
                              (List.filter_map
                                 (function
                                   | J.String root -> Some root
                                   | _ -> None)
                                 items);
                          thread.saved_roots_cwd <-
                            J.string_field "cwd" settings
                      | Some J.Null ->
                          thread.runtime_workspace_roots <- None;
                          thread.saved_roots_cwd <- None
                      | _ -> ())
                  | None -> ())
              | _ -> ())
            lines;
          (match List.rev lines with
          | last :: _ -> (
              match epoch_of_rfc3339 last.timestamp with
              | Some epoch ->
                  thread.updated_at <- epoch;
                  thread.recency_at <- epoch
              | None -> ())
          | [] -> ());
          thread.persisted_turns <- List.length thread.turns;
          thread.next_rollout_ordinal <-
            List.fold_left
              (fun acc line ->
                max acc (Option.value line.ordinal ~default:(-1) + 1))
              0 lines;
          Ok thread)

(* Find a rollout file by thread id under sessions/ then
   archived_sessions/ (find_thread_path_by_id_str order). *)
let find_rollout_path ~codex_home thread_id =
  let suffix = "-" ^ thread_id ^ ".jsonl" in
  let has_suffix name =
    let n = String.length name and m = String.length suffix in
    n >= m && String.sub name (n - m) m = suffix
    && String.length name > 8
    && String.sub name 0 8 = "rollout-"
  in
  let rec walk dir depth =
    if depth > 4 then None
    else
      match Sys.readdir dir with
      | exception Sys_error _ -> None
      | names ->
          Array.to_list names
          |> List.find_map (fun name ->
                 let full = Filename.concat dir name in
                 if has_suffix name then Some full
                 else if
                   try Sys.is_directory full with Sys_error _ -> false
                 then walk full (depth + 1)
                 else None)
  in
  match walk (Filename.concat codex_home sessions_subdir) 0 with
  | Some _ as found -> found
  | None -> walk (Filename.concat codex_home archived_sessions_subdir) 0

(* session_index.jsonl: append-only {id, thread_name, updated_at}
   entries; lookup is latest-wins (session_index.rs). *)
(* thread_goal_updated event_msg line (protocol.rs EventMsg):
   goal objective survives cold resume as preview *)
let append_goal_rollout thread goal =
  match thread.rollout_path with
  | Some path when not thread.ephemeral ->
      let ordinal = thread.next_rollout_ordinal in
      append_rollout_line path
        (rollout_line_json
           ~timestamp:(rfc3339_of_epoch (now_seconds ()))
           ~ordinal ~tag:"event_msg"
           (J.Object
              [
                ("type", J.String "thread_goal_updated");
                ("thread_id", J.String thread.id);
                ("goal", goal_json thread.id goal);
              ]));
      thread.next_rollout_ordinal <- ordinal + 1
  | _ -> ()

(* History-resume instantiation persists the supplied
   ResponseItems as response_item rollout lines after
   session_meta (InitialHistory::Forked rollout write); items
   without an id gain a msg_ id.  They sit outside any turn,
   so they reconstruct no turns and set no stored preview. *)
let append_history_rollout_items thread items =
  match thread.rollout_path with
  | Some path when not thread.ephemeral ->
      List.iter
        (fun item ->
          let item =
            match (item, J.find "id" item) with
            | J.Object fields, None ->
                J.Object
                  (("id", J.String ("msg_" ^ uuid_v7 ())) :: fields)
            | _ -> item
          in
          let ordinal = thread.next_rollout_ordinal in
          append_rollout_line path
            (rollout_line_json
               ~timestamp:(rfc3339_of_epoch (now_seconds ()))
               ~ordinal ~tag:"response_item" item);
          thread.next_rollout_ordinal <- ordinal + 1)
        items
  | _ -> ()

let append_thread_name ~codex_home ~thread_id ~thread_name =
  run_sqlite_projection
    (Filename.concat codex_home "state_5.sqlite")
    (Printf.sprintf "UPDATE threads SET name = %s WHERE id = %s;\n"
       (sql_quote thread_name) (sql_quote thread_id));
  append_rollout_line
    (Filename.concat codex_home session_index_file_name)
    (J.Object
       [
         ("id", J.String thread_id);
         ("thread_name", J.String thread_name);
         ("updated_at", J.String (rfc3339_of_epoch (now_seconds ())));
       ])

let find_thread_name ~codex_home thread_id =
  let path = Filename.concat codex_home session_index_file_name in
  match open_in_bin path with
  | exception Sys_error _ -> None
  | ic ->
      let found = ref None in
      (try
         while true do
           let raw = input_line ic in
           match J.parse raw with
           | Ok json
             when J.string_field "id" json = Some thread_id ->
               found := J.string_field "thread_name" json
           | _ -> ()
         done
       with End_of_file -> ());
      close_in ic;
      !found

(* Cold hydration (thread-store scan): a fresh process lists,
   reads and archives stored threads without resuming them, so
   session creation scans sessions/ + archived_sessions/
   rollout files into the store as notLoaded threads.  Already
   known ids (live threads) are never overwritten. *)
let hydrate_from_rollouts store ~codex_home =
  let rec walk dir depth acc =
    if depth > 4 then acc
    else
      match Sys.readdir dir with
      | exception Sys_error _ -> acc
      | names ->
          Array.fold_left
            (fun acc name ->
              let full = Filename.concat dir name in
              if
                String.length name > 8
                && String.sub name 0 8 = "rollout-"
                && Filename.check_suffix name ".jsonl"
              then full :: acc
              else if
                try Sys.is_directory full with Sys_error _ -> false
              then walk full (depth + 1) acc
              else acc)
            acc names
  in
  let load ~archived path =
    match read_rollout_lines path with
    | Error _ -> ()
    | Ok (lines, _skipped) -> (
        match thread_of_rollout_lines lines with
        | Error _ -> ()
        | Ok thread ->
            if find store thread.id = None then begin
              thread.archived <- archived;
              thread.loaded <- false;
              thread.rollout_path <- Some path;
              if thread.name = None then
                thread.name <-
                  find_thread_name ~codex_home thread.id;
              ignore (add_thread store thread)
            end)
  in
  List.iter (load ~archived:false)
    (List.sort String.compare
       (walk (Filename.concat codex_home sessions_subdir) 0 []));
  List.iter (load ~archived:true)
    (List.sort String.compare
       (walk (Filename.concat codex_home archived_sessions_subdir) 0 []))

(* ---------- paginated history cursors ----------
   thread-store HistoryCursor {requestedThreadId, rolloutOrdinal,
   includeAnchor, scope:{kind:turns|itemsByCreatedAtOrdinal|
   itemsByUpdatedAtOrdinal}} serialized as compact JSON
   (thread_history/read.rs serialize_cursor/parse_cursor).
   A turn's anchor ordinal is its turn_started rollout ordinal;
   unpersisted turns anchor at their 1-based position (session_
   meta is ordinal 0), matching the first-turn ordinal 1. *)

let turn_anchor_ordinal index (turn : turn) =
  if turn.ordinal >= 0 then turn.ordinal else index + 1

let history_cursor_json ~thread_id ~ordinal ~include_anchor ~scope =
  J.to_string
    (J.Object
       [
         ("requestedThreadId", J.String thread_id);
         ("rolloutOrdinal", J.int ordinal);
         ("includeAnchor", J.Bool include_anchor);
         ("scope", J.Object [ ("kind", J.String scope) ]);
       ])

let parse_history_cursor ~thread_id ~scope cursor =
  match J.parse cursor with
  | Ok json
    when J.string_field "requestedThreadId" json = Some thread_id
         && (match J.find "scope" json with
            | Some scope_json ->
                J.string_field "kind" scope_json = Some scope
            | None -> false) -> (
      match J.find "rolloutOrdinal" json with
      | Some value -> (
          match J.as_int value with
          | Some ordinal ->
              Ok
                ( ordinal,
                  J.bool_field "includeAnchor" json = Some true )
          | None -> Error cursor)
      | None -> Error cursor)
  | _ -> Error cursor

(* thread/turns/list page algebra (paginate_thread_turns +
   paginated store page): sortDirection desc is the default
   newest-first; backwardsCursor anchors the first row of the
   page (includeAnchor true), nextCursor the last row
   (includeAnchor false) when more remain.  Page size clamps
   to 1..=100, default 25 (thread_turns_page_size). *)
let turns_page thread ~cursor ~limit ~sort_direction =
  let page_size =
    match limit with
    | Some n -> max 1 (min 100 n)
    | None -> 25
  in
  let keyed =
    List.mapi
      (fun index turn -> (turn_anchor_ordinal index turn, turn))
      thread.turns
  in
  let anchor =
    match cursor with
    | None -> Ok None
    | Some cursor -> (
        match
          parse_history_cursor ~thread_id:thread.id ~scope:"turns"
            cursor
        with
        | Ok (ordinal, include_anchor) ->
            if
              List.exists
                (fun (o, _) -> o = ordinal)
                keyed
            then Ok (Some (ordinal, include_anchor))
            else
              Error
                "invalid cursor: anchor turn is no longer present"
        | Error _ ->
            Error
              (Printf.sprintf "invalid cursor: %s" cursor))
  in
  match anchor with
  | Error _ as e -> e
  | Ok anchor ->
      let ordered =
        match sort_direction with
        | Some "asc" -> keyed
        | _ -> List.rev keyed
      in
      let retained =
        match anchor with
        | None -> ordered
        | Some (ordinal, include_anchor) ->
            List.filter
              (fun (o, _) ->
                match sort_direction with
                | Some "asc" ->
                    if include_anchor then o >= ordinal else o > ordinal
                | _ ->
                    if include_anchor then o <= ordinal else o < ordinal)
              ordered
      in
      let more = List.length retained > page_size in
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      let page = take page_size retained in
      let backwards_cursor =
        match page with
        | (ordinal, _) :: _ ->
            Some
              (history_cursor_json ~thread_id:thread.id ~ordinal
                 ~include_anchor:true ~scope:"turns")
        | [] -> None
      in
      let next_cursor =
        if more then
          match List.rev page with
          | (ordinal, _) :: _ ->
              Some
                (history_cursor_json ~thread_id:thread.id ~ordinal
                   ~include_anchor:false ~scope:"turns")
          | [] -> None
        else None
      in
      Ok (List.map snd page, next_cursor, backwards_cursor)

(* thread/items/list page algebra (fix round 14;
   thread_processor thread_items_list_response_inner +
   thread-store list_items): ascending is the default,
   page size clamps to 1..=100 default 25, opaque cursor is
   the HistoryCursor scope itemsByCreatedAtOrdinal, an item
   anchor {type:"item",itemId} is exclusive in the requested
   direction within the named turn.  Item ordinal is the
   response_item rollout ordinal (turn anchor + 1 + index in
   the persisted layout). *)
let item_entries (thread : thread) =
  List.concat
    (List.mapi
       (fun index turn ->
         let anchor = turn_anchor_ordinal index turn in
         List.mapi
           (fun i item -> (anchor + 1 + i, turn, item))
           turn.items)
       thread.turns)

let items_page (thread : thread) ~turn_id ~cursor ~limit ~sort_direction =
  let page_size =
    match limit with Some n -> max 1 (min 100 n) | None -> 25
  in
  let descending = sort_direction = Some "desc" in
  let entries =
    item_entries thread
    |> List.filter (fun (_, (turn : turn), _) ->
           match turn_id with
           | None -> true
           | Some wanted -> turn.id = wanted)
  in
  let anchor =
    match cursor with
    | None -> Ok None
    | Some (`Opaque cursor) -> (
        match
          parse_history_cursor ~thread_id:thread.id
            ~scope:"itemsByCreatedAtOrdinal" cursor
        with
        | Ok (ordinal, include_anchor) ->
            Ok (Some (ordinal, include_anchor))
        | Error _ ->
            Error (Printf.sprintf "invalid cursor: %s" cursor))
    | Some (`Anchor item_id) -> (
        match
          List.find_opt
            (fun (_, _, item) ->
              J.string_field "id" item = Some item_id)
            entries
        with
        | Some (ordinal, _, _) -> Ok (Some (ordinal, false))
        | None ->
            Error
              "invalid cursor: anchor item is no longer present")
  in
  match anchor with
  | Error _ as error -> error
  | Ok anchor ->
      let ordered = if descending then List.rev entries else entries in
      let retained =
        match anchor with
        | None -> ordered
        | Some (ordinal, include_anchor) ->
            List.filter
              (fun (o, _, _) ->
                if descending then
                  if include_anchor then o <= ordinal else o < ordinal
                else if include_anchor then o >= ordinal
                else o > ordinal)
              ordered
      in
      let more = List.length retained > page_size in
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      let page = take page_size retained in
      let cursor_of (ordinal, _, _) include_anchor =
        history_cursor_json ~thread_id:thread.id ~ordinal
          ~include_anchor ~scope:"itemsByCreatedAtOrdinal"
      in
      let backwards_cursor =
        match page with
        | first :: _ -> Some (cursor_of first true)
        | [] -> None
      in
      let next_cursor =
        if more then
          match List.rev page with
          | last :: _ -> Some (cursor_of last false)
          | [] -> None
        else None
      in
      Ok
        ( List.map (fun (_, (turn : turn), item) -> (turn, item)) page,
          next_cursor,
          backwards_cursor )

(* thread/timeline/list page algebra (fix round 14;
   thread-store local/thread_history/realtime list_timeline):
   entries keyed (position, kind, id) with kind turnStarted=0,
   item=1, realtime=2, turnCompleted=3, newest first; cursor
   is compact JSON {threadId,position,kind,id} of the last
   entry of the page, exclusive; page size clamps 1..=100
   default 25.  Positions are rollout ordinals: turn_started
   line, response_item lines, terminal event_msg line. *)
type timeline_entry = {
  position : int;
  kind : int;
  entry_id : string;
  json : J.t;
}

let timeline_entries (thread : thread) =
  List.concat
    (List.mapi
       (fun index turn ->
         let anchor = turn_anchor_ordinal index turn in
         let started =
           {
             position = anchor;
             kind = 0;
             entry_id = turn.id;
             json =
               J.Object
                 [
                   ("type", J.String "turnStarted");
                   ("position", J.int anchor);
                   ("turnId", J.String turn.id);
                   ( "startedAt",
                     match turn.started_at with
                     | Some at -> J.int at
                     | None -> J.Null );
                 ];
           }
         in
         let items =
           List.mapi
             (fun i item ->
               let position = anchor + 1 + i in
               {
                 position;
                 kind = 1;
                 entry_id =
                   Option.value (J.string_field "id" item)
                     ~default:"";
                 json =
                   J.Object
                     [
                       ("type", J.String "item");
                       ("position", J.int position);
                       ("turnId", J.String turn.id);
                       ("item", item);
                     ];
               })
             turn.items
         in
         let completed =
           if turn.end_ordinal >= 0 then
             [
               {
                 position = turn.end_ordinal;
                 kind = 3;
                 entry_id = turn.id;
                 json =
                   J.Object
                     [
                       ("type", J.String "turnCompleted");
                       ("position", J.int turn.end_ordinal);
                       ("turnId", J.String turn.id);
                       ( "status",
                         J.String (turn_status_string turn.status) );
                       ( "error",
                         match turn.error with
                         | Some error -> error
                         | None -> J.Null );
                       ( "startedAt",
                         match turn.started_at with
                         | Some at -> J.int at
                         | None -> J.Null );
                       ( "completedAt",
                         match turn.completed_at with
                         | Some at -> J.int at
                         | None -> J.Null );
                       ( "durationMs",
                         match turn.duration_ms with
                         | Some ms -> J.int ms
                         | None -> J.Null );
                     ];
               };
             ]
           else []
         in
         started :: items @ completed)
       thread.turns)

let timeline_page (thread : thread) ~cursor ~limit =
  let page_size =
    match limit with Some n -> max 1 (min 100 n) | None -> 25
  in
  let cursor_key =
    match cursor with
    | None -> Ok None
    | Some cursor -> (
        match J.parse cursor with
        | Ok json -> (
            match
              ( J.string_field "threadId" json,
                J.find "position" json,
                J.find "kind" json,
                J.string_field "id" json )
            with
            | Some owner, Some position, Some kind, Some entry_id
              -> (
                match (J.as_int position, J.as_int kind) with
                | Some position, Some kind ->
                    if owner <> thread.id then
                      Error
                        "thread timeline cursor belongs to \
                         another thread"
                    else Ok (Some (position, kind, entry_id))
                | _ -> Error "invalid thread timeline cursor")
            | _ -> Error "invalid thread timeline cursor")
        | Error _ -> Error "invalid thread timeline cursor")
  in
  match cursor_key with
  | Error _ as error -> error
  | Ok cursor_key ->
      let key entry = (entry.position, entry.kind, entry.entry_id) in
      let ordered =
        timeline_entries thread
        |> List.filter (fun entry ->
               match cursor_key with
               | None -> true
               | Some cursor -> key entry < cursor)
        |> List.sort (fun a b -> compare (key b) (key a))
      in
      let more = List.length ordered > page_size in
      let rec take n = function
        | [] -> []
        | x :: xs -> if n <= 0 then [] else x :: take (n - 1) xs
      in
      let page = take page_size ordered in
      let next_cursor =
        if more then
          match List.rev page with
          | last :: _ ->
              Some
                (J.to_string
                   (J.Object
                      [
                        ("threadId", J.String thread.id);
                        ("position", J.int last.position);
                        ("kind", J.int last.kind);
                        ("id", J.String last.entry_id);
                      ]))
          | [] -> None
        else None
      in
      Ok (List.map (fun entry -> entry.json) page, next_cursor)
