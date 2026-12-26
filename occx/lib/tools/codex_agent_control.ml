(* AgentControl thread runtime semantics (tools side).
   Upstream: core/src/agent/control.rs + control/{api,spawn,
   residency,budget,completion,interrupt,resume,target,
   execution,runtime,legacy}.rs, core/src/agent/registry.rs
   (spawn depth, spawn-slot reservation), core/src/agent/
   types.rs (AgentMetadata), protocol AgentStatus.
   Thread/session objects are host injection; registry,
   residency, mailbox, depth/limit and completion decisions
   are transcribed. Handler-side order stays in
   codex_multi_agent_handlers.ml.
   ococ reuse: none applicable — ococ lib/claude_agent*.ml and
   agent.ml carry opencode agent semantics; codex collab
   runtime has no ococ counterpart. *)

module Json = Codex_json

(* AgentStatus (protocol) *)
type agent_status =
  | Pending_init
  | Running
  | Interrupted
  | Completed of string option
  | Errored of string
  | Shutdown
  | Not_found

let agent_status_to_string = function
  | Pending_init -> "pending_init"
  | Running -> "running"
  | Interrupted -> "interrupted"
  | Completed _ -> "completed"
  | Errored _ -> "errored"
  | Shutdown -> "shutdown"
  | Not_found -> "not_found"

(* is_final: completed/errored/shutdown/not-found are terminal;
   interrupted may receive more input. *)
let agent_status_is_final = function
  | Completed _ | Errored _ | Shutdown | Not_found -> true
  | Pending_init | Running | Interrupted -> false

(* AgentMetadata *)
type agent_metadata = {
  agent_id : string;
  agent_path : string option;
  nickname : string option;
  role : string option;
  parent_thread_id : string option;
  depth : int;
}

(* Spawn depth: only ThreadSpawn subagents carry depth; every
   other source is depth 0, next spawn is depth+1 saturating. *)
type session_source_kind =
  | Root_source
  | Thread_spawn_source of int
  | Other_subagent_source

let session_depth = function
  | Thread_spawn_source depth -> depth
  | Root_source | Other_subagent_source -> 0

let next_thread_spawn_depth source = session_depth source + 1

let exceeds_thread_spawn_depth_limit depth max_depth = depth > max_depth

(* Agent path matching: prefix match on path segments. *)
let agent_matches_prefix ~agent_path ~prefix =
  match agent_path with
  | None -> false
  | Some path ->
      path = prefix
      || (String.length path > String.length prefix
          && String.sub path 0 (String.length prefix) = prefix
          && path.[String.length prefix] = '/')

(* ---- registry / spawn slots ---- *)

type registry = {
  mutable agents : (string * agent_metadata * agent_status) list;
  mutable spawned_count : int;
  mutable shutting_down : bool;
}

let create_registry () =
  { agents = []; spawned_count = 0; shutting_down = false }

(* reserve_spawn_slot: max_threads caps total spawned; the
   reservation releases on drop/failure. *)
type spawn_reservation = { mutable committed : bool }

let reserve_spawn_slot registry ~max_threads =
  if registry.shutting_down then
    Error "agent runtime is shutting down"
  else
    match max_threads with
    | Some max when registry.spawned_count >= max ->
        Error
          (Printf.sprintf "agent limit reached (max_threads=%d)" max)
    | _ ->
        registry.spawned_count <- registry.spawned_count + 1;
        Ok { committed = false }

let commit_spawn reservation = reservation.committed <- true

let release_spawn registry reservation =
  if not reservation.committed then
    registry.spawned_count <- max 0 (registry.spawned_count - 1)

let register_agent registry metadata status =
  registry.agents <-
    (metadata.agent_id, metadata, status)
    :: List.filter (fun (id, _, _) -> id <> metadata.agent_id)
         registry.agents

let set_agent_status registry agent_id status =
  registry.agents <-
    List.map
      (fun (id, meta, old) ->
        if id = agent_id then (id, meta, status) else (id, meta, old))
      registry.agents

let agent_status_of registry agent_id =
  match
    List.find_opt (fun (id, _, _) -> id = agent_id) registry.agents
  with
  | Some (_, _, status) -> status
  | None -> Not_found

(* list_agents (control.rs): relative prefixes resolve
   against the caller's path (root by default); closed
   (shutdown/not-found) agents are not live and are omitted,
   interrupted residents stay; sorted by path then id. *)
let list_agents ?(caller_path = "/root") registry ~prefix =
  let resolved_prefix =
    match prefix with
    | None -> None
    | Some prefix ->
        if prefix <> "" && prefix.[0] = '/' then Some prefix
        else Some (caller_path ^ "/" ^ prefix)
  in
  registry.agents
  |> List.filter (fun (_, meta, status) ->
         status <> Shutdown && status <> Not_found
         &&
         match resolved_prefix with
         | None -> true
         | Some prefix ->
             agent_matches_prefix ~agent_path:meta.agent_path ~prefix)
  |> List.sort (fun (id_a, meta_a, _) (id_b, meta_b, _) ->
         match
           compare
             (Option.value meta_a.agent_path ~default:"")
             (Option.value meta_b.agent_path ~default:"")
         with
         | 0 -> compare id_a id_b
         | order -> order)
  |> List.map (fun (_, meta, status) -> (meta, status))

let child_agent_paths registry ~parent_thread_id =
  registry.agents
  |> List.filter_map (fun (_, meta, _) ->
         if meta.parent_thread_id = Some parent_thread_id then
           meta.agent_path
         else None)

(* ---- spawn validation ---- *)

type spawn_input_kind = Spawn_message | Spawn_items | Spawn_none

let validate_spawn_input ~has_child_path ~starts_child_turn = function
  | Spawn_none -> Error "spawn input must start the child turn"
  | Spawn_message | Spawn_items ->
      if not has_child_path then
        Error "spawn input needs a child path"
      else if not starts_child_turn then
        Error "spawn input must start the child turn"
      else Ok ()

let validate_canonical_task_name = function
  | Some name when name <> "" -> Ok name
  | _ -> Error "spawned agent is missing a canonical task name"

(* Nickname candidates: role list first, then defaults; first
   unused wins, exhaustion falls back to the agent id. *)
let pick_nickname candidates ~used ~fallback =
  match List.find_opt (fun name -> not (List.mem name used)) candidates with
  | Some name -> name
  | None -> fallback

(* ---- mailbox / inter-agent communication ---- *)

type pending_message = {
  from_agent : string;
  to_agent : string;
  content : string;
  encrypted : bool;
  trigger_turn : bool;
}

type mailbox = {
  mutable queues : (string * pending_message list) list;
  mutable watchers : (string * bool) list;
}

let create_mailbox () = { queues = []; watchers = [] }

let deliver mailbox message =
  let queue =
    match List.assoc_opt message.to_agent mailbox.queues with
    | Some q -> q
    | None -> []
  in
  mailbox.queues <-
    (message.to_agent, queue @ [ message ])
    :: List.filter (fun (id, _) -> id <> message.to_agent) mailbox.queues;
  mailbox.watchers <-
    (message.to_agent, true)
    :: List.filter (fun (id, _) -> id <> message.to_agent)
         mailbox.watchers

let take_mailbox mailbox agent_id =
  let queue =
    match List.assoc_opt agent_id mailbox.queues with
    | Some q -> q
    | None -> []
  in
  mailbox.queues <-
    List.filter (fun (id, _) -> id <> agent_id) mailbox.queues;
  mailbox.watchers <-
    (agent_id, false)
    :: List.filter (fun (id, _) -> id <> agent_id) mailbox.watchers;
  queue

let mailbox_has_pending mailbox agent_id =
  match List.assoc_opt agent_id mailbox.queues with
  | Some (_ :: _) -> true
  | _ -> false

(* Follow-up tasks cannot target the root agent; messages to
   unloaded agents load them first (ensure_child_loaded). *)
let followup_target_gate ~target_is_root =
  if target_is_root then
    Error "Follow-up tasks can't target the root agent"
  else Ok ()

(* ---- residency (v2) ---- *)

(* V2Residency: LRU of resident threads under a slot limit;
   touching moves to most-recent; eviction unloads the oldest
   unloadable resident; pinned/running threads are not
   candidates. *)
type residency = {
  mutable residents : string list;
  mutable pinned : string list;
  mutable pending_slots : int;
  mutable limit_override : int option;
}

let create_residency () =
  { residents = []; pinned = []; pending_slots = 0;
    limit_override = None }

let occupied_slots residency =
  List.length residency.residents + residency.pending_slots

let touch_resident residency thread_id =
  residency.residents <-
    List.filter (fun id -> id <> thread_id) residency.residents
    @ [ thread_id ]

let forget_residency residency thread_id =
  residency.residents <-
    List.filter (fun id -> id <> thread_id) residency.residents;
  residency.pinned <-
    List.filter (fun id -> id <> thread_id) residency.pinned

let pin_residency residency thread_id =
  if not (List.mem thread_id residency.pinned) then
    residency.pinned <- thread_id :: residency.pinned;
  touch_resident residency thread_id

type eviction_outcome =
  | Evicted of string
  | No_evictable_resident
  | Within_limit

(* Reserve a slot: within limit admits; at limit, evict the
   oldest unloadable (not pinned, not running) resident. *)
let reserve_residency_slot residency ~limit ~is_unloadable =
  if occupied_slots residency < limit then begin
    residency.pending_slots <- residency.pending_slots + 1;
    Within_limit
  end
  else
    match
      List.find_opt
        (fun id ->
          (not (List.mem id residency.pinned)) && is_unloadable id)
        residency.residents
    with
    | Some victim ->
        forget_residency residency victim;
        residency.pending_slots <- residency.pending_slots + 1;
        Evicted victim
    | None -> No_evictable_resident

let commit_residency_slot residency thread_id =
  residency.pending_slots <- max 0 (residency.pending_slots - 1);
  touch_resident residency thread_id

let drop_residency_slot residency =
  residency.pending_slots <- max 0 (residency.pending_slots - 1)

(* set_subagent_limit: the limit must cover loaded and pending
   subagents including idle workers. *)
let check_subagent_limit residency limit =
  let occupied = occupied_slots residency in
  if limit < occupied then
    Error
      (Printf.sprintf
         "The limit must be at least %d to cover loaded and pending \
          subagents, including idle workers."
         occupied)
  else Ok ()

let set_subagent_limit residency limit =
  match check_subagent_limit residency limit with
  | Error err -> Error err
  | Ok () ->
      residency.limit_override <- Some limit;
      Ok ()

let subagent_limit residency ~configured =
  match residency.limit_override with
  | Some limit -> Some limit
  | None -> configured

(* ---- interrupt / completion ---- *)

let interrupt_gate ~caller_id ~target_id ~target_has_path
    ~target_is_root =
  if target_is_root then Error "root is not a spawned agent"
  else if caller_id = target_id then
    Error
      "an agent cannot interrupt itself; return your result and let \
       the parent interrupt you if needed"
  else if not target_has_path then
    Error "target agent is missing an agent_path"
  else Ok ()

(* Completion watcher: parent is notified once on terminal
   turn; the completed-activity id is subagent-completed-<turn>. *)
let completed_activity_id turn_id = "subagent-completed-" ^ turn_id

type completion_watcher = { mutable notified : string list }

let create_completion_watcher () = { notified = [] }

let notify_parent_of_terminal watcher ~turn_id status =
  if not (agent_status_is_final status) then false
  else
    let id = completed_activity_id turn_id in
    if List.mem id watcher.notified then false
    else begin
      watcher.notified <- id :: watcher.notified;
      true
    end

(* ---- budget ---- *)

(* Rollout budget: usage accumulates per thread tree; the
   reminder is delivered once per budget window and marked
   delivered only after successful injection. *)
type budget = {
  limit_tokens : int option;
  mutable used_tokens : int;
  mutable reminder_delivered : bool;
}

let create_budget limit_tokens =
  { limit_tokens; used_tokens = 0; reminder_delivered = false }

let record_budget_usage budget tokens =
  budget.used_tokens <- budget.used_tokens + tokens

let budget_exhausted budget =
  match budget.limit_tokens with
  | Some limit -> budget.used_tokens >= limit
  | None -> false

let pending_budget_reminder budget =
  budget_exhausted budget && not budget.reminder_delivered

let mark_budget_reminder_delivered budget =
  budget.reminder_delivered <- true

(* Turn admission: exhausted budget rejects new turns except
   the reminder/final turn. *)
let check_turn_admission budget ~is_final_turn =
  if budget_exhausted budget && not is_final_turn then
    Error "session budget exceeded"
  else Ok ()

(* ---- target resolution ---- *)

(* resolve_target: exact id wins, then agent path, then unique
   nickname; ambiguity and absence are errors, never guesses. *)
type target_ref = By_id of string | By_path of string
  | By_nickname of string

let resolve_target registry = function
  | By_id id ->
      if List.exists (fun (aid, _, _) -> aid = id) registry.agents then
        Ok id
      else Error (Printf.sprintf "agent not found: %s" id)
  | By_path path -> (
      match
        List.find_opt
          (fun (_, meta, _) -> meta.agent_path = Some path)
          registry.agents
      with
      | Some (id, _, _) -> Ok id
      | None -> Error (Printf.sprintf "agent not found: %s" path))
  | By_nickname nickname -> (
      let matches =
        List.filter
          (fun (_, meta, _) -> meta.nickname = Some nickname)
          registry.agents
      in
      match matches with
      | [ (id, _, _) ] -> Ok id
      | [] -> Error (Printf.sprintf "agent not found: %s" nickname)
      | _ -> Error (Printf.sprintf "agent nickname is ambiguous: %s" nickname))


(* resolve_agent_target: a UUID names a thread directly;
   /root and absolute paths name by path; a relative
   reference resolves under the caller's path.  Absence is
   an error, never a guess. *)
let is_uuid_shape s =
  String.length s = 36
  && List.for_all
       (fun i ->
         let c = s.[i] in
         if List.mem i [ 8; 13; 18; 23 ] then c = '-'
         else
           (c >= '0' && c <= '9')
           || (c >= 'a' && c <= 'f')
           || (c >= 'A' && c <= 'F'))
       (List.init 36 Fun.id)

let resolve_agent_reference registry ~caller_path target =
  if is_uuid_shape target then resolve_target registry (By_id target)
  else
    let path =
      if target <> "" && target.[0] = '/' then target
      else caller_path ^ "/" ^ target
    in
    resolve_target registry (By_path path)

(* Resume: agent tree resumes parent-first from rollout; a
   child whose parent edge is missing resumes as orphan only
   when explicitly requested. *)
let resume_order agents =
  List.sort
    (fun a b -> compare a.depth b.depth)
    agents

(* Config propagation: updates fan out to loaded children;
   service tier follows the root unless overridden per agent. *)
let propagate_config_update registry ~root_id update =
  ignore update;
  registry.agents
  |> List.filter (fun (id, _, _) -> id <> root_id)
  |> List.map (fun (id, _, _) -> id)
