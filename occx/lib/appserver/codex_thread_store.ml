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
  mutable status : turn_status;
  started_at : int option;
  mutable completed_at : int option;
  mutable duration_ms : int option;
  mutable items : J.t list; (* ThreadItem JSON, insertion order *)
  mutable error : J.t option;
  input : J.t; (* raw UserInput array *)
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

type queued = { queue_id : string; input : J.t; mutable position : int }

type thread = {
  id : string;
  session_id : string;
  mutable name : string option;
  model : string option;
  model_provider : string;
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
  mutable metadata : (string * J.t) list;
  mutable settings : J.t option;
  mutable memory_mode : string;
  mutable elicitation_count : int;
  mutable subscribed : bool;
  forked_from_id : string option;
  parent_thread_id : string option;
}

type section = { section_id : string; mutable section_name : string }

type project = {
  project_id : string;
  mutable project_name : string;
  mutable root : string option;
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
  error : string option;
}

let core_pending =
  { notifications = []; items = []; final_text = None; error = None }

let core_text ?(notifications = []) ?(items = []) text =
  { notifications; items; final_text = Some text; error = None }

let core_error ?(notifications = []) ?(items = []) message =
  { notifications; items; final_text = None; error = Some message }

type core_hook = { run_turn : thread -> turn -> core_turn_result }

let no_core_hook = { run_turn = (fun _ _ -> core_pending) }

type store = {
  threads : (string, thread) Hashtbl.t;
  mutable order : string list; (* creation order, newest last *)
  sections : (string, section) Hashtbl.t;
  projects : (string, project) Hashtbl.t;
  mutable next_id : int;
  mutable core : core_hook;
}

let create () =
  {
    threads = Hashtbl.create 16;
    order = [];
    sections = Hashtbl.create 4;
    projects = Hashtbl.create 4;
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

let create_thread store ~model ~model_provider ~cwd ~ephemeral
    ?forked_from_id ?parent_thread_id () =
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
      metadata = [];
      settings = None;
      memory_mode = "enabled";
      elicitation_count = 0;
      subscribed = true;
      forked_from_id;
      parent_thread_id;
    }

let find store id = Hashtbl.find_opt store.threads id

let remove store id =
  let existed = Hashtbl.mem store.threads id in
  Hashtbl.remove store.threads id;
  store.order <- List.filter (fun x -> x <> id) store.order;
  existed

let list_threads store ~archived =
  store.order
  |> List.filter_map (find store)
  |> List.filter (fun t -> t.archived = archived)
  |> List.rev (* newest first, upstream thread/list default sort *)

let thread_status_json thread =
  if thread.active_turn_id <> None then
    J.Object
      [ ("type", J.String "active"); ("activeFlags", J.Array []) ]
  else P.thread_status_idle

let thread_json ~cli_version thread =
  let base =
    P.thread_to_json ~id:thread.id ~session_id:thread.session_id
      ~model_provider:thread.model_provider ~model:thread.model
      ~cwd:thread.cwd ~cli_version ~created_at:thread.created_at
      ~updated_at:thread.updated_at ~status:(thread_status_json thread)
      ~ephemeral:thread.ephemeral ~preview:thread.preview
  in
  match base with
  | J.Object fields ->
      let set key value fields =
        (key, value) :: List.remove_assoc key fields
      in
      let fields =
        fields
        |> set "name" (J.opt_string thread.name)
        |> set "forkedFromId" (J.opt_string thread.forked_from_id)
        |> set "parentThreadId" (J.opt_string thread.parent_thread_id)
        |> set "turns"
             (J.Array
                (List.map
                   (fun (turn : turn) ->
                     P.turn_to_json ~id:turn.id
                       ~status:
                         (match turn.status with
                         | In_progress -> `In_progress
                         | Completed -> `Completed
                         | Interrupted -> `Interrupted
                         | Failed -> `Failed)
                       ~started_at:turn.started_at)
                   thread.turns))
      in
      J.Object fields
  | other -> other

let turn_json (turn : turn) =
  let base =
    P.turn_to_json ~id:turn.id
      ~status:
        (match turn.status with
        | In_progress -> `In_progress
        | Completed -> `Completed
        | Interrupted -> `Interrupted
        | Failed -> `Failed)
      ~started_at:turn.started_at
  in
  match base with
  | J.Object fields ->
      let set key value fields =
        (key, value) :: List.remove_assoc key fields
      in
      J.Object
        (fields
        |> set "items" (J.Array turn.items)
        |> set "error" (Option.value turn.error ~default:J.Null)
        |> set "completedAt"
             (match turn.completed_at with
             | Some n -> J.int n
             | None -> J.Null)
        |> set "durationMs"
             (match turn.duration_ms with
             | Some n -> J.int n
             | None -> J.Null))
  | other -> other

let start_turn store thread input =
  let turn =
    {
      id = fresh_id store "turn";
      status = In_progress;
      started_at = Some (now_seconds ());
      completed_at = None;
      duration_ms = None;
      items = [];
      error = None;
      input;
    }
  in
  thread.turns <- thread.turns @ [ turn ];
  thread.active_turn_id <- Some turn.id;
  thread.updated_at <- now_seconds ();
  turn

let finish_turn thread (turn : turn) status =
  turn.status <- status;
  turn.completed_at <- Some (now_seconds ());
  (match turn.started_at with
  | Some started ->
      turn.duration_ms <- Some ((now_seconds () - started) * 1000)
  | None -> ());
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
      ("source", P.session_source_to_json P.default_session_source);
      ( "history_mode",
        J.String
          (P.thread_history_mode_to_string P.default_thread_history_mode) );
      ("model_provider", J.String thread.model_provider);
    ]
  in
  let fields =
    match thread.forked_from_id with
    | Some id -> fields @ [ ("forked_from_id", J.String id) ]
    | None -> fields
  in
  let fields =
    match thread.parent_thread_id with
    | Some id -> fields @ [ ("parent_thread_id", J.String id) ]
    | None -> fields
  in
  J.Object fields

(* Persist a thread: session_meta line first, then one event_msg
   line per turn boundary + response_item lines for turn items.
   Ephemeral threads are never persisted upstream. *)
let persist_thread ~codex_home ~cli_version ~originator thread =
  if thread.ephemeral then None
  else
    let path =
      rollout_path ~codex_home ~archived:thread.archived
        ~thread_id:thread.id thread.created_at
    in
    let ordinal = ref 0 in
    let emit tag payload =
      append_rollout_line path
        (rollout_line_json
           ~timestamp:(rfc3339_of_epoch (now_seconds ()))
           ~ordinal:!ordinal ~tag payload);
      incr ordinal
    in
    emit "session_meta"
      (session_meta_payload ~thread ~cli_version ~originator);
    List.iter
      (fun (turn : turn) ->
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
        List.iter (fun item -> emit "response_item" item) turn.items;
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
             ]))
      thread.turns;
    Some path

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
              created_at = now_seconds ();
              updated_at = now_seconds ();
              archived = false;
              preview = "";
              turns = [];
              active_turn_id = None;
              goal = None;
              queue = [];
              attachments = [];
              section_id = None;
              metadata = [];
              settings = None;
              memory_mode = "enabled";
              elicitation_count = 0;
              subscribed = false;
              forked_from_id = J.string_field "forked_from_id" payload;
              parent_thread_id =
                J.string_field "parent_thread_id" payload;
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
                          status = In_progress;
                          started_at =
                            (match J.find "started_at" line.payload with
                            | Some v -> J.as_int v
                            | None -> None);
                          completed_at = None;
                          duration_ms = None;
                          items = [];
                          error = None;
                          input = J.Array [];
                        }
                      in
                      thread.turns <- thread.turns @ [ turn ];
                      current := Some turn
                  | Some ("turn_complete" | "turn_aborted" | "error") -> (
                      match !current with
                      | Some turn ->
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
let append_thread_name ~codex_home ~thread_id ~thread_name =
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
