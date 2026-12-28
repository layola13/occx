(* Bounded, shared Git-root discovery for optional metadata:
   the utils/git-discovery crate body plus the
   get_git_repo_root probe it runs, which earlier config
   rounds only met through project-root marker facts.

   Upstream correspondence (baseline 52baeae):
   - utils/git-discovery/src/lib.rs (120 lines):
     GitRootDiscovery with capacity-bounded detached probes,
     one outstanding probe shared per cwd, entries retained
     through caller cancellation, no completed-result cache.
   - utils/git-discovery/src/git_root_discovery_tests.rs
     (185 lines): sharing/cancellation/capacity/no-cache
     behaviour pinned as decision checks in the scan module.
   - git-utils/src/info.rs get_git_repo_root /
     find_ancestor_git_entry: the default root finder.

   Concurrency is modelled as explicit state transitions
   (join / start / wait-for-capacity / complete / cancel),
   exactly the decisions the async body makes; threads,
   Tokio notification and the filesystem probe itself stay
   injected.  Nothing here spawns a thread or touches the
   filesystem (transcription only).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): path parent/join spelling
   follows Codex_config_plugin_namespace and
   Codex_config_path_utilities.  ococ has no bounded shared
   probe registry; that is new, transcribed from upstream.
   照抄登记: capacity, worker thread name and spawn-failure
   warning wording live in code only. *)

let git_root_discovery_coverage =
  [ ("GitRootDiscovery capacity", "eight concurrent root probes");
    ("discover join arm",
     "same cwd joins the outstanding probe, even at capacity");
    ("discover start arm",
     "entry inserted before spawn, waiters notified");
    ("discover wait arm",
     "capacity waits are cancellable, keys uncanonicalized");
    ("probe completion",
     "guard removes entry and notifies, result not cached");
    ("spawn failure",
     "guard drop frees entry, waiters resolve to None");
    ("get_git_repo_root",
     "file base uses parent, ancestor .git with HEAD rule") ]

let max_concurrent_root_probes = 8
let probe_thread_name = "codex-git-root"
let spawn_failure_warning = "failed to start optional Git root probe"

(* ---------- get_git_repo_root (git-utils info.rs) ---------- *)

type git_probe_facts = {
  is_dir : string -> bool;
  path_exists : string -> bool;
  dot_git_is_dir : string -> bool;
}

let path_join root component =
  if root = "" then component
  else if root.[String.length root - 1] = '/' then root ^ component
  else root ^ "/" ^ component

(* Path::pop / Path::parent: removes the last component;
   false (None) only at the filesystem root and for the
   empty path.  A trailing separator does not create an
   empty component, repeated separators collapse, and a
   single relative component pops to the empty path (so
   the ancestor walk still probes "./.git" as ".git" and a
   relative file base resolves through parent ""). *)
let path_pop path =
  let rec trim text =
    let n = String.length text in
    if n > 1 && text.[n - 1] = '/' then
      trim (String.sub text 0 (n - 1))
    else text
  in
  let trimmed = trim path in
  if trimmed = "" || trimmed = "/" then None
  else
    let rec find i =
      if i < 0 then None
      else if trimmed.[i] = '/' then Some i
      else find (i - 1)
    in
    match find (String.length trimmed - 1) with
    | None -> Some ""
    | Some i ->
        let parent = trim (String.sub trimmed 0 i) in
        if parent = "" then Some "/" else Some parent

let path_parent path = path_pop path

(* find_ancestor_git_entry: walk ancestors; a .git entry
   counts when it exists and is either not a directory
   (worktree/submodule gitfile) or a directory containing
   HEAD. *)
let find_ancestor_git_entry facts base_dir =
  let rec go dir =
    let dot_git = path_join dir ".git" in
    if
      facts.path_exists dot_git
      && ((not (facts.dot_git_is_dir dot_git))
          || facts.path_exists (path_join dot_git "HEAD"))
    then Some (dir, dot_git)
    else
      match path_pop dir with
      | Some parent -> go parent
      | None -> None
  in
  go base_dir

let get_git_repo_root facts base_dir =
  let base =
    if facts.is_dir base_dir then Some base_dir
    else path_parent base_dir
  in
  match base with
  | None -> None
  | Some base ->
      Option.map fst (find_ancestor_git_entry facts base)

(* ---------- GitRootDiscovery state machine ---------- *)

(* One outstanding probe per cwd.  The result cell is the
   shared oneshot: None until the worker sends, then the
   root option every waiter observes.  A dropped sender
   (spawn failure) resolves waiters to None via
   unwrap_or_default. *)
type root_probe = {
  probe_cwd : string;
  mutable probe_result : string option option;
  mutable probe_waiters : int;
}

type git_root_discovery = {
  discovery_capacity : int;
  mutable in_flight : (string * root_probe) list;
  mutable capacity_notifications : int;
}

let git_root_discovery_new ?(capacity = max_concurrent_root_probes) ()
    =
  { discovery_capacity = capacity; in_flight = [];
    capacity_notifications = 0 }

let git_root_discovery_default () = git_root_discovery_new ()

let in_flight_count discovery = List.length discovery.in_flight

let in_flight_cwds discovery = List.map fst discovery.in_flight

let notify_waiters discovery =
  discovery.capacity_notifications <-
    discovery.capacity_notifications + 1

type discover_outcome =
  | Discover_joined of root_probe
  | Discover_started of root_probe
  | Discover_wait_for_capacity

(* One pass of the discover loop.  The capacity-changed
   future is created before the capacity check upstream, so
   a completion racing the check still wakes the waiter;
   here the caller re-runs this step after each notification.
   Joining an existing probe never consumes capacity, even
   when the registry is full.  Starting inserts the entry
   before spawning and notifies other waiters so duplicates
   of the new cwd can join.  Keys are compared without
   filesystem canonicalization. *)
let discover_step discovery cwd =
  match List.assoc_opt cwd discovery.in_flight with
  | Some probe ->
      probe.probe_waiters <- probe.probe_waiters + 1;
      Discover_joined probe
  | None ->
      if in_flight_count discovery < discovery.discovery_capacity
      then begin
        let probe =
          { probe_cwd = cwd; probe_result = None;
            probe_waiters = 1 }
        in
        discovery.in_flight <-
          discovery.in_flight @ [ (cwd, probe) ];
        notify_waiters discovery;
        Discover_started probe
      end
      else Discover_wait_for_capacity

(* Worker completion: the ProbeGuard drop removes the entry
   and notifies capacity waiters BEFORE the result is sent
   upstream (drop(probe) precedes result_tx.send), so a
   queued probe for another cwd may start while waiters of
   this probe still resolve.  Completed results are not
   cached: the next discover for the same cwd starts fresh. *)
let probe_guard_drop discovery probe =
  discovery.in_flight <-
    List.filter
      (fun (cwd, entry) -> not (cwd = probe.probe_cwd && entry == probe))
      discovery.in_flight;
  notify_waiters discovery

let probe_complete discovery probe root =
  probe_guard_drop discovery probe;
  probe.probe_result <- Some root

(* Spawn failure: the closure and its guard drop without
   running, freeing the entry; the dropped sender resolves
   every waiter to None.  The warning carries the io error
   upstream; the wording is pinned here. *)
let probe_spawn_failed discovery probe =
  probe_guard_drop discovery probe;
  probe.probe_result <- Some None;
  spawn_failure_warning

(* Dropping a discover future cancels only the wait: the
   entry, its capacity slot and the worker are retained
   through caller cancellation, including cancellation of
   every waiter. *)
let discover_cancel probe =
  if probe.probe_waiters > 0 then
    probe.probe_waiters <- probe.probe_waiters - 1

let probe_await probe = probe.probe_result

(* Synchronous composition for callers that run the finder
   inline: start-or-join, run the injected finder for a
   started probe, complete it.  A wait-for-capacity outcome
   is returned to the caller instead of blocking, mirroring
   the cancellable async wait. *)
let discover_with_finder discovery find_root cwd =
  match discover_step discovery cwd with
  | Discover_joined probe -> `Joined probe
  | Discover_wait_for_capacity -> `Wait_for_capacity
  | Discover_started probe ->
      let root = find_root probe.probe_cwd in
      probe_complete discovery probe root;
      `Completed root

let git_root_discovery_remaining_long_tail =
  [ "real detached threads, Tokio Notify wakeup ordering \
     and runtime-shutdown behaviour (platform capture)";
    "poisoned-mutex recovery on the in-flight registry \
     (state capture)";
    "filesystem canonicalization deliberately absent from \
     keys; symlinked cwd duplicates probe separately (state \
     capture)" ]
