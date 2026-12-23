(* Bounded, shared Git-root discovery for optional metadata,
   transcribed 1:1 from upstream utils/git-discovery/src/lib.rs
   (baseline 52baeae), with the default root finder
   get_git_repo_root / find_ancestor_git_entry from
   git-utils/src/info.rs.

   Each instance bounds detached probes and shares one
   outstanding probe per supplied cwd. Workers retain their
   entries through caller cancellation and remove them when
   filesystem work ends; completed results are not cached.
   Capacity waits are cancellable; keys are compared without
   filesystem canonicalization. Probes never enter the caller's
   blocking pool, so a stuck filesystem cannot keep runtime
   shutdown waiting for optional metadata work.

   Reuse: copy-style, no ocaml_opencode_lib link; the worker
   thread is a plain Thread (upstream spawns a detached OS
   thread named "codex-git-root"), and the shared future is a
   mutex/condition result cell. *)

let max_concurrent_root_probes = 8
let probe_thread_name = "codex-git-root"
let spawn_failure_warning = "failed to start optional Git root probe"

(* ---------- default root finder (git-utils/src/info.rs) ---------- *)

let parent_path path =
  if path = "/" then None
  else
    let trimmed =
      let length = String.length path in
      if length > 1 && path.[length - 1] = '/' then
        String.sub path 0 (length - 1)
      else path
    in
    match String.rindex_opt trimmed '/' with
    | None -> None
    | Some 0 -> Some "/"
    | Some index -> Some (String.sub trimmed 0 index)

let join_path dir name =
  if dir = "/" then "/" ^ name
  else if dir <> "" && dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

(* find_ancestor_git_entry over injected filesystem predicates:
   walk up looking for a .git entry that either is not a
   directory (a gitdir file, as in worktrees/submodules) or is a
   directory containing HEAD. Returns (repo_root, dot_git). *)
let find_ancestor_git_entry_with ~exists ~is_dir base_dir =
  let rec go dir =
    let dot_git = join_path dir ".git" in
    if exists dot_git && ((not (is_dir dot_git)) || exists (join_path dot_git "HEAD"))
    then Some (dir, dot_git)
    else
      match parent_path dir with
      | Some parent -> go parent
      | None -> None
  in
  go base_dir

let path_exists path =
  match Unix.stat path with
  | _ -> true
  | exception Unix.Unix_error _ -> false

let path_is_dir path =
  match Unix.stat path with
  | stat -> stat.Unix.st_kind = Unix.S_DIR
  | exception Unix.Unix_error _ -> false

let find_ancestor_git_entry base_dir =
  find_ancestor_git_entry_with ~exists:path_exists ~is_dir:path_is_dir
    base_dir

(* get_git_repo_root: a non-directory base starts from its
   parent; no parent means no root. This does not require the
   git binary or git2. *)
let get_git_repo_root_with ~exists ~is_dir base_dir =
  let base =
    if is_dir base_dir then Some base_dir else parent_path base_dir
  in
  match base with
  | None -> None
  | Some base -> begin
      match find_ancestor_git_entry_with ~exists ~is_dir base with
      | Some (repo_root, _) -> Some repo_root
      | None -> None
    end

let get_git_repo_root base_dir =
  get_git_repo_root_with ~exists:path_exists ~is_dir:path_is_dir base_dir

(* ---------- shared probe machinery ---------- *)

type shared_root_probe = {
  probe_mutex : Mutex.t;
  probe_condition : Condition.t;
  probe_result : string option option ref;
}

let shared_root_probe_new () =
  {
    probe_mutex = Mutex.create ();
    probe_condition = Condition.create ();
    probe_result = ref None;
  }

let shared_root_probe_await probe =
  Mutex.lock probe.probe_mutex;
  let rec wait () =
    match !(probe.probe_result) with
    | Some result -> result
    | None ->
        Condition.wait probe.probe_condition probe.probe_mutex;
        wait ()
  in
  let result = wait () in
  Mutex.unlock probe.probe_mutex;
  result

let shared_root_probe_complete probe result =
  Mutex.lock probe.probe_mutex;
  probe.probe_result := Some result;
  Condition.broadcast probe.probe_condition;
  Mutex.unlock probe.probe_mutex

type git_root_discovery = {
  capacity : int;
  in_flight_mutex : Mutex.t;
  in_flight : (string * shared_root_probe) list ref;
  capacity_condition : Condition.t;
  find_root : string -> string option;
}

let git_root_discovery_with_capacity capacity find_root =
  {
    capacity;
    in_flight_mutex = Mutex.create ();
    in_flight = ref [];
    capacity_condition = Condition.create ();
    find_root;
  }

let git_root_discovery_default () =
  git_root_discovery_with_capacity max_concurrent_root_probes
    get_git_repo_root

(* The admission decision inside discover's loop, extracted
   verbatim: join the cwd's existing probe if one is
   outstanding; otherwise start a probe when in-flight count is
   below capacity; otherwise wait for capacity to change.
   Keys compare without filesystem canonicalization. *)
type admission =
  | Join_existing
  | Start_probe
  | Wait_for_capacity

let admission_of in_flight_keys capacity cwd =
  if List.mem cwd in_flight_keys then Join_existing
  else if List.length in_flight_keys < capacity then Start_probe
  else Wait_for_capacity

let in_flight_keys discovery =
  List.map fst !(discovery.in_flight)

let in_flight_count discovery =
  Mutex.lock discovery.in_flight_mutex;
  let count = List.length !(discovery.in_flight) in
  Mutex.unlock discovery.in_flight_mutex;
  count

(* ProbeGuard drop: the worker owns the entry, including during
   cancellation or unwinding; dropping removes it and wakes
   capacity waiters. *)
let probe_guard_drop discovery cwd =
  Mutex.lock discovery.in_flight_mutex;
  discovery.in_flight :=
    List.filter (fun (key, _) -> key <> cwd) !(discovery.in_flight);
  Condition.broadcast discovery.capacity_condition;
  Mutex.unlock discovery.in_flight_mutex

(* discover: join the cwd's existing probe, waiting for
   capacity to start a detached worker when necessary. Dropping
   the wait cancels only the wait; the entry survives caller
   cancellation because the worker owns it. A failed spawn
   drops the guard, so the entry is removed, capacity waiters
   are woken, and joiners observe the default None. *)
let discover discovery cwd =
  let rec admit () =
    Mutex.lock discovery.in_flight_mutex;
    match List.assoc_opt cwd !(discovery.in_flight) with
    | Some probe ->
        Mutex.unlock discovery.in_flight_mutex;
        (probe, false)
    | None ->
        if List.length !(discovery.in_flight) < discovery.capacity then begin
          let probe = shared_root_probe_new () in
          discovery.in_flight := (cwd, probe) :: !(discovery.in_flight);
          Mutex.unlock discovery.in_flight_mutex;
          (probe, true)
        end
        else begin
          Condition.wait discovery.capacity_condition
            discovery.in_flight_mutex;
          Mutex.unlock discovery.in_flight_mutex;
          admit ()
        end
  in
  let probe, is_new = admit () in
  if is_new then begin
    (* Other waiters for this cwd can now join the new probe. *)
    Mutex.lock discovery.in_flight_mutex;
    Condition.broadcast discovery.capacity_condition;
    Mutex.unlock discovery.in_flight_mutex;
    let worker () =
      let root =
        match discovery.find_root cwd with
        | root -> root
        | exception _ -> None
      in
      probe_guard_drop discovery cwd;
      shared_root_probe_complete probe root
    in
    match Thread.create worker () with
    | _thread -> ()
    | exception _ ->
        (* A failed spawn drops the closure and its guard; do
           not hold the map lock while doing so. *)
        probe_guard_drop discovery cwd;
        shared_root_probe_complete probe None
  end;
  shared_root_probe_await probe

(* Completed results are not cached: once filesystem work ends
   the entry is gone, so a later discover for the same cwd
   starts a fresh probe. This predicate exposes that state for
   the integrator's adoption trace. *)
let has_outstanding_probe discovery cwd =
  Mutex.lock discovery.in_flight_mutex;
  let present = List.mem_assoc cwd !(discovery.in_flight) in
  Mutex.unlock discovery.in_flight_mutex;
  present

(* ---------- precision checks (registered, not executed) ---------- *)

let fake_fs entries =
  let exists path = List.mem_assoc path entries in
  let is_dir path =
    match List.assoc_opt path entries with
    | Some true -> true
    | _ -> false
  in
  (exists, is_dir)

let git_root_discovery_checks =
  let exists, is_dir =
    fake_fs
      [
        ("/repo", true);
        ("/repo/.git", true);
        ("/repo/.git/HEAD", false);
        ("/repo/sub", true);
        ("/repo/sub/deep", true);
        ("/wt", true);
        ("/wt/.git", false);
        ("/bare/.git", true);
        ("/bare", true);
        ("/bare/sub", true);
      ]
  in
  [
    ( "ancestor git dir with head",
      find_ancestor_git_entry_with ~exists ~is_dir "/repo/sub/deep"
      = Some ("/repo", "/repo/.git") );
    ( "gitdir file counts as entry",
      get_git_repo_root_with ~exists ~is_dir "/wt" = Some "/wt" );
    ( "git dir without head is skipped",
      get_git_repo_root_with ~exists ~is_dir "/bare/sub" = None );
    ( "non-directory base starts at parent",
      get_git_repo_root_with ~exists ~is_dir "/repo/sub/file.txt"
      = Some "/repo" );
    ( "root has no parent",
      parent_path "/" = None && parent_path "/repo" = Some "/"
      && parent_path "relative" = None );
    ( "join path root and trailing slash",
      join_path "/" ".git" = "/.git"
      && join_path "/repo/" ".git" = "/repo/.git"
      && join_path "/repo" ".git" = "/repo/.git" );
    ( "admission joins existing probe",
      admission_of [ "/a"; "/b" ] 8 "/a" = Join_existing );
    ( "admission starts below capacity",
      admission_of [ "/a" ] 8 "/b" = Start_probe );
    ( "admission waits at capacity",
      admission_of
        [ "/1"; "/2"; "/3"; "/4"; "/5"; "/6"; "/7"; "/8" ]
        max_concurrent_root_probes "/9"
      = Wait_for_capacity );
    ( "admission join beats capacity",
      admission_of
        [ "/1"; "/2"; "/3"; "/4"; "/5"; "/6"; "/7"; "/8" ]
        max_concurrent_root_probes "/8"
      = Join_existing );
    ( "keys compared without canonicalization",
      admission_of [ "/repo" ] 8 "/repo/" = Start_probe
      && admission_of [ "/repo" ] 8 "/repo" = Join_existing );
    ( "capacity constant and thread name",
      max_concurrent_root_probes = 8
      && probe_thread_name = "codex-git-root" );
    ( "shared probe completes joiners",
      let probe = shared_root_probe_new () in
      shared_root_probe_complete probe (Some "/repo");
      shared_root_probe_await probe = Some "/repo" );
    ( "probe guard drop removes entry",
      let discovery =
        git_root_discovery_with_capacity 2 (fun _ -> None)
      in
      discovery.in_flight :=
        [ ("/a", shared_root_probe_new ()); ("/b", shared_root_probe_new ()) ];
      probe_guard_drop discovery "/a";
      in_flight_keys discovery = [ "/b" ]
      && not (has_outstanding_probe discovery "/a") );
  ]

let git_root_discovery_checks_pass =
  List.for_all (fun (_, ok) -> ok) git_root_discovery_checks

let git_root_discovery_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    git_root_discovery_checks
