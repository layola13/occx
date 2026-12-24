(* Completeness deepening round 22 (appserver line): executable
   request-serialization queue scheduler for
   app-server/src/request_serialization.rs (openai/codex 52baeae),
   the 4 census entries that stayed Blocked on async gate
   shutdown / cross-key concurrency timing:
   different_keys_run_concurrently,
   later_shared_read_waits_behind_writer_queued_during_running_read,
   shutdown_of_live_gate_skips_already_queued_requests,
   startup_config_reads_run_concurrently_and_exclude_writes.

   Mirrored rules: each queue key drains independently, so a
   blocked exclusive request on one key never blocks another key.
   A drain batch is either one exclusive request or the maximal
   run of shared reads at the queue front.  While shared reads
   run, newly enqueued shared reads join the running batch only
   when they reach the pending front -- a writer queued during
   the running read bars every later read behind it until the
   writer itself has run.  discard_closed drops pending requests
   whose connection gate is closed (background work has no gate
   and is retained); the running request is untouched, so gate
   shutdown waits for it while already-queued requests are
   skipped.  Scope mapping: Global/GlobalSharedRead keep the
   global key with exclusive/shared access, thread/process/
   session/watch/oauth scopes are exclusive and keyed (process
   scopes also by connection); startup config reads (hooks/list,
   configRequirements/read, config/read, skills/list) are shared
   reads on the "config" key and config writes are exclusive on
   the same key.  Live async execution stays pending per
   COVERAGE.md.  ococ overlap registered only. *)

let transcribed_modules =
  [ ("app-server/src/request_serialization.rs", 959) ]

type access = Exclusive | Shared_read

type queue_key =
  | Global of string
  | Thread of string
  | Thread_path of string
  | Command_exec_process of int * string (* connection, process *)
  | Process of int * string (* connection, handle *)
  | Fuzzy_file_search_session of string
  | Fs_watch of int * string (* connection, watch *)
  | Mcp_oauth of string

type scope =
  | Scope_global of string
  | Scope_global_shared_read of string
  | Scope_thread of string
  | Scope_thread_path of string
  | Scope_command_exec_process of string
  | Scope_process of string
  | Scope_fuzzy_file_search_session of string
  | Scope_fs_watch of string
  | Scope_mcp_oauth of string

let key_and_access_of_scope ~connection_id = function
  | Scope_global name -> (Global name, Exclusive)
  | Scope_global_shared_read name -> (Global name, Shared_read)
  | Scope_thread thread_id -> (Thread thread_id, Exclusive)
  | Scope_thread_path path -> (Thread_path path, Exclusive)
  | Scope_command_exec_process process_id ->
      (Command_exec_process (connection_id, process_id), Exclusive)
  | Scope_process handle -> (Process (connection_id, handle), Exclusive)
  | Scope_fuzzy_file_search_session session_id ->
      (Fuzzy_file_search_session session_id, Exclusive)
  | Scope_fs_watch watch_id ->
      (Fs_watch (connection_id, watch_id), Exclusive)
  | Scope_mcp_oauth server_name -> (Mcp_oauth server_name, Exclusive)

(* Startup config surface on the shared "config" key. *)
let config_scope_of_method = function
  | "hooks/list" | "configRequirements/read" | "config/read"
  | "skills/list" | "externalAgentConfig/import/readHistories" ->
      Some (Scope_global_shared_read "config")
  | "config/batchWrite" | "config/value/write" ->
      Some (Scope_global "config")
  | _ -> None

(* ---------- scheduler ---------- *)

type request = {
  id : int;
  access : access;
  gate : int option; (* None = background work, no connection gate *)
}

type queue = {
  mutable pending : request list;
  mutable running : request list;
}

type scheduler = {
  queues : (queue_key * queue) list ref;
  closed_gates : int list ref;
  started : int list ref; (* in start order *)
  skipped : int list ref; (* dropped before running, in drop order *)
}

let scheduler_new () =
  { queues = ref []; closed_gates = ref []; started = ref []; skipped = ref [] }

let find_queue scheduler key = List.assoc_opt key !(scheduler.queues)

let gate_is_closed scheduler = function
  | None -> false
  | Some gate -> List.mem gate !(scheduler.closed_gates)

let close_gate scheduler gate =
  if not (List.mem gate !(scheduler.closed_gates)) then
    scheduler.closed_gates := gate :: !(scheduler.closed_gates)

(* Start the next batch from the pending front: one exclusive, or
   the maximal consecutive shared-read run.  Closed-gate requests
   at the front are skipped (gate.run refuses them) and draining
   continues with the following requests. *)
let rec start_next_batch scheduler queue =
  match queue.pending with
  | [] -> ()
  | front :: rest ->
      if gate_is_closed scheduler front.gate then begin
        queue.pending <- rest;
        scheduler.skipped := !(scheduler.skipped) @ [ front.id ];
        start_next_batch scheduler queue
      end
      else if front.access = Exclusive then begin
        queue.pending <- rest;
        queue.running <- [ front ];
        scheduler.started := !(scheduler.started) @ [ front.id ]
      end
      else begin
        let rec take_shared acc = function
          | ({ access = Shared_read; _ } as req) :: tail
            when not (gate_is_closed scheduler req.gate) ->
              take_shared (req :: acc) tail
          | remaining -> (List.rev acc, remaining)
        in
        let batch, remaining = take_shared [] queue.pending in
        queue.pending <- remaining;
        queue.running <- batch;
        scheduler.started :=
          !(scheduler.started) @ List.map (fun req -> req.id) batch
      end

(* While shared reads run, a changed queue lets front shared
   reads join the batch; a queued writer at the front bars them. *)
let join_running_reads scheduler queue =
  match queue.running with
  | { access = Shared_read; _ } :: _ ->
      let rec take_shared acc = function
        | ({ access = Shared_read; _ } as req) :: tail
          when not (gate_is_closed scheduler req.gate) ->
            take_shared (req :: acc) tail
        | remaining -> (List.rev acc, remaining)
      in
      let batch, remaining = take_shared [] queue.pending in
      queue.pending <- remaining;
      queue.running <- queue.running @ batch;
      scheduler.started :=
        !(scheduler.started) @ List.map (fun req -> req.id) batch
  | _ -> ()

let enqueue scheduler key request =
  match find_queue scheduler key with
  | None ->
      (* First request for the key spawns its drain task. *)
      let queue = { pending = [ request ]; running = [] } in
      scheduler.queues := (key, queue) :: !(scheduler.queues);
      start_next_batch scheduler queue
  | Some queue ->
      queue.pending <- queue.pending @ [ request ];
      join_running_reads scheduler queue

let enqueue_background scheduler key ~id access =
  enqueue scheduler key { id; access; gate = None }

(* Finish a running request; when the batch empties the next
   batch starts, and an empty queue is removed so a later enqueue
   spawns a fresh drain. *)
let finish scheduler key id =
  match find_queue scheduler key with
  | None -> ()
  | Some queue ->
      queue.running <- List.filter (fun req -> req.id <> id) queue.running;
      if queue.running = [] then begin
        start_next_batch scheduler queue;
        if queue.running = [] && queue.pending = [] then
          scheduler.queues :=
            List.filter (fun (k, _) -> k <> key) !(scheduler.queues)
      end

(* discard_closed: drop pending closed-gate requests on every
   queue (background retained); running work is untouched.  A
   queue whose pending front was dropped while reads run may now
   admit the shared reads behind it. *)
let discard_closed scheduler =
  List.iter
    (fun (_key, queue) ->
      let kept, dropped =
        List.partition
          (fun req -> not (gate_is_closed scheduler req.gate))
          queue.pending
      in
      if dropped <> [] then begin
        queue.pending <- kept;
        scheduler.skipped :=
          !(scheduler.skipped) @ List.map (fun req -> req.id) dropped;
        join_running_reads scheduler queue
      end)
    !(scheduler.queues)

let running_ids scheduler key =
  match find_queue scheduler key with
  | None -> []
  | Some queue -> List.map (fun req -> req.id) queue.running

let pending_ids scheduler key =
  match find_queue scheduler key with
  | None -> []
  | Some queue -> List.map (fun req -> req.id) queue.pending

let started_ids scheduler = !(scheduler.started)
let skipped_ids scheduler = !(scheduler.skipped)

(* Gate shutdown waits while any request admitted through the
   gate is still running. *)
let shutdown_waits scheduler gate =
  List.exists
    (fun (_key, queue) ->
      List.exists (fun req -> req.gate = Some gate) queue.running)
    !(scheduler.queues)
