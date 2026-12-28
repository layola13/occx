(* Shallow-pin deepening round 23 (2026-12-25), protocol line:
   executable semantic 1:1 pins for 40 Registered_semantics
   cases completing runtime/memories.rs (39) and
   runtime/memory_versions_tests.rs (1). Each check is named by
   its upstream test fn and transcribes that test's assertion
   semantics against Codex_state_db (stage1/phase2 job claims,
   outputs, selection ranking, retention prune, polluted
   enqueue, versioned v1/v2 stores) and the delete_thread
   orchestration in Codex_state_goals_logs_queue_runtime, over
   the real state/memories SQLite databases. Modelled deltas,
   as in prior rounds: async surfaces are their synchronous
   bodies -- concurrent upstream claims run sequentially, each
   statement still atomic in SQLite, so exactly-one-claimed and
   running-cap outcomes hold exactly; generated UUIDs are fixed
   stable ids; direct SQL in pins mirrors the upstream tests'
   own sqlx setup/assertion queries. ococ overlap registered
   only: ococ has no codex state memories surface; nothing
   reused. *)

module Db = Codex_state_db
module Runtime = Codex_state_goals_logs_queue_runtime
module R = Codex_rollout

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto23-mem-%s-%d-%d" label (Unix.getpid ())
         !counter)
  in
  R.mkdir_p dir;
  dir

let tid n = Printf.sprintf "00000000-0000-4000-8000-%012d" n
let owner = tid 900001
let owner_b = tid 900002
let now_secs () = Db.now_secs ()
let day = 86400L
let is_ok = function Ok _ -> true | Error _ -> false
let ok_value = function Ok v -> Some v | Error _ -> None
let ok_bool = function Ok true -> true | _ -> false

(* initialized DB paths, cached per home+kind: init_db itself
   revalidates migrations on every production call, the cache
   only spares the pins' own setup/assertion queries *)
let db_cache : (string, string) Hashtbl.t = Hashtbl.create 32

let db_of home kind =
  let key =
    home ^ "|"
    ^ (match kind with
       | Db.Db_state -> "state"
       | Db.Db_memories -> "memories"
       | Db.Db_memories_v2 -> "memories_v2"
       | _ -> "other")
  in
  match Hashtbl.find_opt db_cache key with
  | Some path -> path
  | None -> (
      match Db.init_db ~codex_home:home kind with
      | Ok path ->
          Hashtbl.replace db_cache key path;
          path
      | Error _ -> "")

let mem_db home = db_of home Db.Db_memories
let state_db home = db_of home Db.Db_state

let sql_exec db sql = is_ok (Db.exec_sql db sql)

let sql_rows db columns rest =
  match Db.query db columns rest with Ok rows -> rows | Error _ -> []

let sql_int db expr rest =
  match sql_rows db [ expr ] rest with
  | [ cell ] :: _ -> Db.cell_int64 cell
  | _ -> -1L

let sql_text db expr rest =
  match sql_rows db [ expr ] rest with
  | [ cell ] :: _ -> cell
  | _ -> None

let mem_int home expr rest = sql_int (mem_db home) expr rest

let mem_exec home sql = sql_exec (mem_db home) sql

let state_exec home sql = sql_exec (state_db home) sql

let job_int home kind key field =
  mem_int home field
    (Printf.sprintf "FROM jobs WHERE kind = %s AND job_key = %s"
       (Db.sql_text kind) (Db.sql_text key))

let phase2_status home =
  sql_text (mem_db home) "status"
    (Printf.sprintf "FROM jobs WHERE kind = %s AND job_key = %s"
       (Db.sql_text Db.job_kind_memory_consolidate_global)
       (Db.sql_text Db.memory_consolidation_job_key))

let age_phase2_success home =
  mem_exec home
    (Printf.sprintf
       "UPDATE jobs SET finished_at = %Ld WHERE kind = %s AND job_key = %s;"
       (Int64.sub (now_secs ())
          (Int64.add
             (Int64.of_int Db.phase2_success_cooldown_seconds)
             1L))
       (Db.sql_text Db.job_kind_memory_consolidate_global)
       (Db.sql_text Db.memory_consolidation_job_key))

(* test_thread_metadata: source "cli", preview "hello",
   rollout-<id>.jsonl, created=updated=recency *)
let add_thread home id ?cwd ?(updated_ms = 1700000000000L)
    ?(history_mode = "legacy") ?git_branch ?attached () =
  let metadata =
    Db.builder_build
      ~rollout_path:(home ^ "/rollout-" ^ id ^ ".jsonl")
      ~created_at_ms:updated_ms ~source:"cli" None
      ~default_provider:"test-provider"
  in
  let secs = Int64.div updated_ms 1000L in
  let metadata =
    { metadata with
      Db.id;
      created_at = secs;
      updated_at = secs;
      recency_at = secs;
      created_at_ms = updated_ms;
      updated_at_ms = updated_ms;
      recency_at_ms = updated_ms;
      history_mode;
      preview = Some "hello";
      first_user_message = Some "hello";
      cwd = Option.value cwd ~default:(home ^ "/workspace");
      git_branch;
      attached_thread_parent_id = attached }
  in
  is_ok (Db.upsert_thread (state_db home) metadata)

let claim home id source ?(worker = owner) ?(max_running = 64) () =
  Db.try_claim_stage1_job ~codex_home:home ~thread_id:id ~worker_id:worker
    ~source_updated_at:source ~lease_seconds:3600
    ~max_running_jobs:max_running

let claimed_token = function
  | Ok (Db.Stage1_claimed { ownership_token }) -> Some ownership_token
  | _ -> None

let is_claimed outcome = claimed_token outcome <> None

let succeed home id token source raw summary slug =
  ok_bool
    (Db.mark_stage1_job_succeeded ~codex_home:home ~thread_id:id
       ~ownership_token:token
       { (Db.stage1_output_blank id) with
         Db.s1_source_updated_at = source;
         s1_raw_memory = raw;
         s1_rollout_summary = summary;
         s1_rollout_slug = slug })

(* claim + succeed in one step; false if either step fails *)
let seed_output home id source raw summary slug =
  match claimed_token (claim home id source ()) with
  | Some token -> succeed home id token source raw summary slug
  | None -> false

let phase2_claim home ?(worker = owner) () =
  Db.try_claim_global_phase2_job ~codex_home:home ~worker_id:worker
    ~lease_seconds:3600

let phase2_claimed = function
  | Ok (Db.Phase2_claimed { ownership_token; input_watermark }) ->
      Some (ownership_token, input_watermark)
  | _ -> None

let phase2_succeed home token watermark outputs =
  ok_bool
    (Db.mark_global_phase2_job_succeeded ~codex_home:home
       ~ownership_token:token ~completed_watermark:watermark
       ~selected_outputs:outputs)

let list_global home n =
  match Db.list_stage1_outputs_for_global ~codex_home:home ~limit:n with
  | Ok outputs -> outputs
  | Error _ -> []

let selection home n max_unused_days =
  match
    Db.get_phase2_input_selection ~codex_home:home ~limit:n
      ~max_unused_days
  with
  | Ok outputs -> outputs
  | Error _ -> []

let output_ids outputs = List.map (fun o -> o.Db.s1_thread_id) outputs

let selected_row home id =
  match
    sql_rows (mem_db home)
      [ "selected_for_phase2"; "selected_for_phase2_source_updated_at" ]
      (Printf.sprintf "FROM stage1_outputs WHERE thread_id = %s"
         (Db.sql_text id))
  with
  | [ selected; source ] :: _ ->
      (Db.cell_int64 (Some (Db.cell_string selected)),
       Db.cell_int64_opt source)
  | _ -> (-1L, None)

let startup_claims home current ~scan_limit ~max_claimed =
  match
    Db.claim_stage1_jobs_for_startup ~codex_home:home
      ~current_thread_id:current
      { Db.startup_scan_limit = scan_limit;
        startup_max_claimed = max_claimed;
        startup_max_age_days = 30L;
        startup_min_rollout_idle_hours = 12L;
        startup_allowed_sources = [ "cli" ];
        startup_lease_seconds = 3600 }
  with
  | Ok claims -> claims
  | Error _ -> []

let set_usage home id usage_count last_usage =
  mem_exec home
    (Printf.sprintf
       "UPDATE stage1_outputs SET usage_count = %s, last_usage = %s WHERE \
        thread_id = %s;"
       (match usage_count with
        | Some n -> Int64.to_string n
        | None -> "NULL")
       (match last_usage with
        | Some n -> Int64.to_string n
        | None -> "NULL")
       (Db.sql_text id))

(* ---- stage1 claims ---- *)

let claim_checks =
  [
    ( "stage1_claim_skips_when_up_to_date",
      let home = temp_home "up-to-date" in
      let id = tid 1 in
      add_thread home id ~cwd:(home ^ "/a") ()
      && (match claimed_token (claim home id 100L ()) with
          | None -> false
          | Some token ->
              succeed home id token 100L "raw" "sum" None
              && claim home id 100L ~worker:owner_b ()
                 = Ok Db.Stage1_skipped_up_to_date
              && is_claimed (claim home id 101L ~worker:owner_b ())) );
    ( "stage1_running_stale_can_be_stolen_but_fresh_running_is_skipped",
      let home = temp_home "stale-steal" in
      let id = tid 1 in
      add_thread home id ()
      && is_claimed (claim home id 100L ())
      && claim home id 100L ~worker:owner_b ()
         = Ok Db.Stage1_skipped_running
      && mem_exec home
           (Printf.sprintf
              "UPDATE jobs SET lease_until = 0 WHERE kind = \
               'memory_stage1' AND job_key = %s;"
              (Db.sql_text id))
      && is_claimed (claim home id 100L ~worker:owner_b ()) );
    ( "stage1_concurrent_claim_for_same_thread_is_conflict_safe",
      let home = temp_home "concurrent-same" in
      let id = tid 1 in
      add_thread home id ()
      &&
      let outcomes =
        [ claim home id 100L (); claim home id 100L ~worker:owner_b () ]
      in
      List.length (List.filter is_claimed outcomes) = 1
      && List.for_all
           (fun outcome ->
             is_claimed outcome || outcome = Ok Db.Stage1_skipped_running)
           outcomes );
    ( "stage1_concurrent_claims_respect_running_cap",
      let home = temp_home "concurrent-cap" in
      let a = tid 1 and b = tid 2 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      &&
      let outcomes =
        [ claim home a 100L ~max_running:1 ();
          claim home b 101L ~worker:owner_b ~max_running:1 () ]
      in
      List.length (List.filter is_claimed outcomes) = 1
      && List.exists
           (fun outcome -> outcome = Ok Db.Stage1_skipped_running)
           outcomes );
    ( "claim_stage1_jobs_filters_by_age_idle_and_current_thread",
      let home = temp_home "startup-filters" in
      let now = now_secs () in
      let ms secs = Int64.mul secs 1000L in
      let current = tid 1 and fresh = tid 2 and just_under = tid 3 in
      let eligible = tid 4 and old = tid 5 in
      add_thread home current ~cwd:(home ^ "/current")
        ~updated_ms:(ms now) ()
      && add_thread home fresh ~cwd:(home ^ "/fresh")
           ~updated_ms:(ms (Int64.sub now 3600L)) ()
      && add_thread home just_under ~cwd:(home ^ "/just-under-idle")
           ~updated_ms:(ms (Int64.add (Int64.sub now (Int64.mul 12L 3600L)) 60L))
           ()
      && add_thread home eligible ~cwd:(home ^ "/eligible-idle")
           ~updated_ms:
             (ms (Int64.sub (Int64.sub now (Int64.mul 12L 3600L)) 60L))
           ~attached:current ()
      && add_thread home old ~cwd:(home ^ "/old")
           ~updated_ms:(ms (Int64.sub now (Int64.mul 31L day))) ()
      &&
      let claims = startup_claims home current ~scan_limit:1 ~max_claimed:5 in
      List.map fst claims = [ eligible ] );
    ( "claim_stage1_jobs_bounds_state_scan_before_memory_probes",
      let home = temp_home "startup-scan-bound" in
      let now = now_secs () in
      let current = tid 1 and up_to_date = tid 2 and stale = tid 3 in
      let newer = Int64.sub now (Int64.mul 13L 3600L) in
      let older = Int64.sub now (Int64.mul 14L 3600L) in
      add_thread home current ~cwd:(home ^ "/current")
        ~updated_ms:(Int64.mul now 1000L) ()
      && add_thread home up_to_date ~cwd:(home ^ "/up-to-date")
           ~updated_ms:(Int64.mul newer 1000L) ()
      && seed_output home up_to_date newer "raw" "summary" None
      && add_thread home stale ~cwd:(home ^ "/stale")
           ~updated_ms:(Int64.mul older 1000L) ()
      && startup_claims home current ~scan_limit:1 ~max_claimed:1 = []
      && List.map fst
           (startup_claims home current ~scan_limit:2 ~max_claimed:1)
         = [ stale ] );
    ( "claim_stage1_jobs_skips_threads_without_enabled_memory",
      let home = temp_home "startup-disabled" in
      let now = now_secs () in
      let eligible_ms =
        Int64.mul (Int64.sub now (Int64.mul 13L 3600L)) 1000L
      in
      let current = tid 1 and disabled = tid 2 in
      let paginated = tid 3 and enabled = tid 4 in
      add_thread home current ~cwd:(home ^ "/current")
        ~updated_ms:(Int64.mul now 1000L) ()
      && add_thread home disabled ~cwd:(home ^ "/disabled")
           ~updated_ms:eligible_ms ~history_mode:"paginated" ()
      && state_exec home
           (Printf.sprintf
              "UPDATE threads SET memory_mode = 'disabled' WHERE id = %s;"
              (Db.sql_text disabled))
      && add_thread home paginated ~cwd:(home ^ "/paginated")
           ~updated_ms:eligible_ms ~history_mode:"paginated" ()
      && add_thread home enabled ~cwd:(home ^ "/enabled")
           ~updated_ms:eligible_ms ()
      &&
      let claimed =
        startup_claims home current ~scan_limit:10 ~max_claimed:10
        |> List.map fst |> List.sort String.compare
      in
      claimed = List.sort String.compare [ enabled; paginated ] );
    ( "clear_memory_data_clears_rows_and_preserves_thread_memory_modes",
      let home = temp_home "clear" in
      let now = Int64.sub (now_secs ()) (Int64.mul 13L 3600L) in
      let enabled = tid 1 and disabled = tid 2 in
      add_thread home enabled ~cwd:(home ^ "/enabled")
        ~updated_ms:(Int64.mul now 1000L) ()
      && seed_output home enabled now "raw" "summary" None
      && is_ok (Db.enqueue_global_consolidation ~codex_home:home
                  ~input_watermark:now)
      && add_thread home disabled ~cwd:(home ^ "/disabled")
           ~updated_ms:(Int64.mul now 1000L) ()
      && state_exec home
           (Printf.sprintf
              "UPDATE threads SET memory_mode = 'disabled' WHERE id = %s;"
              (Db.sql_text disabled))
      && is_ok (Db.clear_memory_data ~codex_home:home)
      && mem_int home "COUNT(*)" "FROM stage1_outputs" = 0L
      && mem_int home "COUNT(*)"
           (Printf.sprintf "FROM jobs WHERE kind = %s OR kind = %s"
              (Db.sql_text Db.job_kind_memory_stage1)
              (Db.sql_text Db.job_kind_memory_consolidate_global))
         = 0L
      && sql_text (state_db home) "memory_mode"
           (Printf.sprintf "FROM threads WHERE id = %s"
              (Db.sql_text enabled))
         = Some "enabled"
      && sql_text (state_db home) "memory_mode"
           (Printf.sprintf "FROM threads WHERE id = %s"
              (Db.sql_text disabled))
         = Some "disabled" );
    ( "claim_stage1_jobs_enforces_global_running_cap",
      let home = temp_home "global-cap" in
      let now = now_secs () in
      let current = tid 1 in
      let eligible = Int64.sub now (Int64.mul 13L 3600L) in
      add_thread home current ~cwd:(home ^ "/current") ()
      &&
      let seeded =
        List.init 80 (fun idx ->
            let id = tid (100 + idx) in
            let updated = Int64.sub eligible (Int64.of_int idx) in
            add_thread home id
              ~cwd:(Printf.sprintf "%s/thread-%d" home idx)
              ~updated_ms:(Int64.mul updated 1000L) ()
            && (idx >= 10
                || mem_exec home
                     (Printf.sprintf
                        "INSERT INTO jobs (kind, job_key, status, \
                         worker_id, ownership_token, started_at, \
                         finished_at, lease_until, retry_at, \
                         retry_remaining, last_error, input_watermark, \
                         last_success_watermark) VALUES \
                         ('memory_stage1', %s, 'running', %s, %s, %Ld, \
                         NULL, %Ld, NULL, 3, NULL, %Ld, NULL);"
                        (Db.sql_text id) (Db.sql_text current)
                        (Db.sql_text (tid (1000 + idx))) now
                        (Int64.add now 3600L) updated)))
        |> List.for_all (fun ok -> ok)
      in
      seeded
      &&
      let claims =
        startup_claims home current ~scan_limit:200 ~max_claimed:64
      in
      List.length claims = 54
      && mem_int home "COUNT(*)"
           (Printf.sprintf
              "FROM jobs WHERE kind = 'memory_stage1' AND status = \
               'running' AND lease_until IS NOT NULL AND lease_until > %Ld"
              (now_secs ()))
         = 64L
      && startup_claims home current ~scan_limit:200 ~max_claimed:64 = [] );
    ( "claim_stage1_jobs_processes_two_full_batches_across_startup_passes",
      let home = temp_home "two-batches" in
      let now = now_secs () in
      let current = tid 1 in
      let eligible = Int64.sub now (Int64.mul 13L 3600L) in
      add_thread home current ~cwd:(home ^ "/current")
        ~updated_ms:(Int64.mul now 1000L) ()
      &&
      let sources =
        List.init 200 (fun idx ->
            let id = tid (100 + idx) in
            let updated = Int64.sub eligible (Int64.of_int idx) in
            ignore
              (add_thread home id
                 ~cwd:(Printf.sprintf "%s/thread-%d" home idx)
                 ~updated_ms:(Int64.mul updated 1000L) ());
            (id, updated))
      in
      let first =
        startup_claims home current ~scan_limit:5000 ~max_claimed:64
      in
      List.length first = 64
      && List.for_all
           (fun (id, token) ->
             succeed home id token (List.assoc id sources) "raw"
               "summary" None)
           first
      && List.length
           (startup_claims home current ~scan_limit:5000 ~max_claimed:64)
         = 64 );
  ]

(* ---- delete / no-output / retry ---- *)

let delete_no_output_checks =
  [
    ( "delete_thread_removes_stage1_output_and_enqueues_phase2_when_selected",
      let home = temp_home "delete-selected" in
      let id = tid 1 in
      add_thread home id ()
      && seed_output home id 100L "raw" "sum" None
      && mem_int home "COUNT(*)"
           (Printf.sprintf "FROM stage1_outputs WHERE thread_id = %s"
              (Db.sql_text id))
         = 1L
      && (match phase2_claimed (phase2_claim home ()) with
          | None -> false
          | Some (token, watermark) ->
              phase2_succeed home token watermark (list_global home 10)
              &&
              let before_delete = now_secs () in
              Runtime.delete_thread ~codex_home:home id = Ok 1
              && mem_int home "COUNT(*)"
                   (Printf.sprintf
                      "FROM stage1_outputs WHERE thread_id = %s"
                      (Db.sql_text id))
                 = 0L
              && phase2_status home = Some "pending"
              && job_int home Db.job_kind_memory_consolidate_global
                   Db.memory_consolidation_job_key "input_watermark"
                 >= before_delete
              && list_global home 10 = []) );
    ( "mark_stage1_job_succeeded_no_output_skips_phase2_when_output_was_already_absent",
      let home = temp_home "no-output-absent" in
      let id = tid 1 in
      add_thread home id ()
      && (match claimed_token (claim home id 100L ()) with
          | None -> false
          | Some token ->
              ok_bool
                (Db.mark_stage1_job_succeeded_no_output ~codex_home:home
                   ~thread_id:id ~ownership_token:token)
              && mem_int home "COUNT(*)"
                   (Printf.sprintf
                      "FROM stage1_outputs WHERE thread_id = %s"
                      (Db.sql_text id))
                 = 0L
              && claim home id 100L ~worker:owner_b ()
                 = Ok Db.Stage1_skipped_up_to_date
              && mem_int home "COUNT(*)"
                   (Printf.sprintf "FROM jobs WHERE kind = %s"
                      (Db.sql_text Db.job_kind_memory_consolidate_global))
                 = 0L) );
    ( "mark_stage1_job_succeeded_no_output_enqueues_phase2_when_deleting_output",
      let home = temp_home "no-output-deleting" in
      let id = tid 1 in
      add_thread home id ()
      && seed_output home id 100L "raw" "sum" None
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              watermark = 100L && phase2_succeed home token watermark []
          | None -> false)
      && (match claimed_token (claim home id 101L ~worker:owner_b ()) with
          | None -> false
          | Some token ->
              ok_bool
                (Db.mark_stage1_job_succeeded_no_output ~codex_home:home
                   ~thread_id:id ~ownership_token:token)
              && mem_int home "COUNT(*)"
                   (Printf.sprintf
                      "FROM stage1_outputs WHERE thread_id = %s"
                      (Db.sql_text id))
                 = 0L
              && age_phase2_success home
              && (match phase2_claimed (phase2_claim home ()) with
                  | Some (token, watermark) ->
                      watermark = 101L
                      && phase2_succeed home token watermark []
                  | None -> false)) );
    ( "stage1_retry_exhaustion_does_not_block_newer_watermark",
      let home = temp_home "retry-exhaustion" in
      let id = tid 1 in
      add_thread home id ()
      &&
      let attempts =
        List.init 3 (fun _ ->
            match claimed_token (claim home id 100L ()) with
            | None -> false
            | Some token ->
                ok_bool
                  (Db.mark_stage1_job_failed ~codex_home:home
                     ~thread_id:id ~ownership_token:token ~error:"boom"
                     ~retry_delay_seconds:0))
        |> List.for_all (fun ok -> ok)
      in
      attempts
      && claim home id 100L () = Ok Db.Stage1_skipped_retry_exhausted
      && is_claimed (claim home id 101L ())
      && job_int home Db.job_kind_memory_stage1 id "retry_remaining" = 3L
      && job_int home Db.job_kind_memory_stage1 id "input_watermark"
         = 101L );
    ( "phase2_global_lock_respects_success_cooldown",
      let home = temp_home "phase2-cooldown" in
      is_ok
        (Db.enqueue_global_consolidation ~codex_home:home
           ~input_watermark:100L)
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              phase2_succeed home token watermark []
          | None -> false)
      && phase2_claim home () = Ok Db.Phase2_skipped_cooldown
      && is_ok
           (Db.enqueue_global_consolidation ~codex_home:home
              ~input_watermark:101L)
      && phase2_claim home () = Ok Db.Phase2_skipped_cooldown
      && age_phase2_success home
      && phase2_claimed (phase2_claim home ()) <> None );
    ( "phase2_global_lock_can_be_claimed_after_retry_budget_is_exhausted",
      let home = temp_home "phase2-retry-exhausted" in
      is_ok
        (Db.enqueue_global_consolidation ~codex_home:home
           ~input_watermark:100L)
      &&
      let attempts =
        List.init 3 (fun _ ->
            match phase2_claimed (phase2_claim home ()) with
            | None -> false
            | Some (token, _) ->
                ok_bool
                  (Db.mark_global_phase2_job_failed ~codex_home:home
                     ~ownership_token:token ~error:"boom"
                     ~retry_delay_seconds:0))
        |> List.for_all (fun ok -> ok)
      in
      attempts
      && job_int home Db.job_kind_memory_consolidate_global
           Db.memory_consolidation_job_key "retry_remaining"
         = 0L
      && phase2_claimed (phase2_claim home ()) <> None );
  ]

(* ---- list / selection / polluted / snapshot ---- *)

let list_selection_checks =
  [
    ( "list_stage1_outputs_for_global_returns_latest_outputs",
      let home = temp_home "list-latest" in
      let a = tid 1 and b = tid 2 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b")
           ~git_branch:"feature/stage1-b" ()
      && seed_output home a 100L "raw memory a" "summary a" None
      && seed_output home b 101L "raw memory b" "summary b"
           (Some "rollout-b")
      &&
      match list_global home 10 with
      | [ first; second ] ->
          first.Db.s1_thread_id = b
          && first.s1_rollout_summary = "summary b"
          && first.s1_rollout_slug = Some "rollout-b"
          && first.s1_cwd = home ^ "/workspace-b"
          && first.s1_git_branch = Some "feature/stage1-b"
          && second.s1_thread_id = a
          && second.s1_rollout_summary = "summary a"
          && second.s1_rollout_slug = None
          && second.s1_cwd = home ^ "/workspace-a"
          && second.s1_git_branch = None
      | _ -> false );
    ( "list_stage1_outputs_for_global_skips_empty_payloads",
      let home = temp_home "list-empty" in
      let non_empty = tid 1 and empty = tid 2 in
      add_thread home non_empty ~cwd:(home ^ "/workspace-non-empty") ()
      && add_thread home empty ~cwd:(home ^ "/workspace-empty") ()
      && mem_exec home
           (Printf.sprintf
              "INSERT INTO stage1_outputs (thread_id, \
               source_updated_at, raw_memory, rollout_summary, \
               generated_at) VALUES (%s, 100, 'raw memory', 'summary', \
               100); INSERT INTO stage1_outputs (thread_id, \
               source_updated_at, raw_memory, rollout_summary, \
               generated_at) VALUES (%s, 101, '', '', 101);"
              (Db.sql_text non_empty) (Db.sql_text empty))
      &&
      match list_global home 1 with
      | [ output ] ->
          output.Db.s1_thread_id = non_empty
          && output.s1_rollout_summary = "summary"
          && output.s1_cwd = home ^ "/workspace-non-empty"
      | _ -> false );
    ( "list_stage1_outputs_for_global_includes_paginated_and_skips_polluted_threads",
      let home = temp_home "list-paginated-polluted" in
      let enabled = tid 1 and polluted = tid 2 in
      add_thread home enabled ~cwd:(home ^ "/workspace-enabled")
        ~history_mode:"paginated" ()
      && add_thread home polluted ~cwd:(home ^ "/workspace-polluted")
           ~history_mode:"paginated" ()
      && seed_output home enabled 100L "raw memory" "summary" None
      && seed_output home polluted 100L "raw memory" "summary" None
      && is_ok
           (Db.set_thread_memory_mode ~codex_home:home polluted "polluted")
      && output_ids (list_global home 10) = [ enabled ] );
    ( "get_phase2_input_selection_returns_current_selected_rows",
      let home = temp_home "selection-current" in
      let a = tid 1 and b = tid 2 and c = tid 3 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      && add_thread home c ~cwd:(home ^ "/workspace-c") ()
      && seed_output home a 100L "raw-100" "summary-100"
           (Some "rollout-a")
      && seed_output home b 101L "raw-101" "summary-101"
           (Some "rollout-b")
      && seed_output home c 102L "raw-102" "summary-102"
           (Some "rollout-c")
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              watermark = 102L
              &&
              let selected =
                list_global home 10
                |> List.filter (fun o ->
                       o.Db.s1_thread_id = c || o.s1_thread_id = a)
              in
              phase2_succeed home token watermark selected
          | None -> false)
      &&
      let selected = selection home 2 36500 in
      output_ids selected = [ b; c ]
      && (match
            List.find_opt (fun o -> o.Db.s1_thread_id = c) selected
          with
          | Some output ->
              output.Db.s1_rollout_path
              = home ^ "/rollout-" ^ c ^ ".jsonl"
          | None -> false) );
    ( "get_phase2_input_selection_excludes_polluted_previous_selection",
      let home = temp_home "selection-polluted" in
      let enabled = tid 1 and polluted = tid 2 in
      add_thread home enabled ~cwd:(home ^ "/" ^ enabled) ()
      && add_thread home polluted ~cwd:(home ^ "/" ^ polluted) ()
      && seed_output home enabled 100L "raw-100" "summary-100" None
      && seed_output home polluted 101L "raw-101" "summary-101" None
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              phase2_succeed home token watermark (list_global home 10)
          | None -> false)
      && is_ok
           (Db.set_thread_memory_mode ~codex_home:home polluted "polluted")
      && output_ids (selection home 2 36500) = [ enabled ] );
    ( "mark_thread_memory_mode_polluted_enqueues_phase2_for_selected_threads",
      let home = temp_home "polluted-enqueues" in
      let id = tid 1 in
      add_thread home id ()
      && seed_output home id 100L "raw" "summary" None
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              phase2_succeed home token watermark (list_global home 10)
          | None -> false)
      && ok_bool (Db.mark_thread_memory_mode_polluted ~codex_home:home id)
      && phase2_status home = Some "pending"
      && age_phase2_success home
      && phase2_claimed (phase2_claim home ()) <> None );
    ( "mark_thread_memory_mode_polluted_enqueues_phase2_when_already_polluted",
      let home = temp_home "already-polluted" in
      let id = tid 1 in
      add_thread home id ()
      && seed_output home id 100L "raw" "summary" None
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              phase2_succeed home token watermark (list_global home 10)
          | None -> false)
      && state_exec home
           (Printf.sprintf
              "UPDATE threads SET memory_mode = 'polluted' WHERE id = %s;"
              (Db.sql_text id))
      && Db.mark_thread_memory_mode_polluted ~codex_home:home id = Ok false
      && phase2_status home = Some "pending"
      && age_phase2_success home
      && phase2_claimed (phase2_claim home ()) <> None );
    ( "get_phase2_input_selection_returns_regenerated_selected_rows",
      let home = temp_home "selection-regenerated" in
      let id = tid 1 in
      add_thread home id ()
      && seed_output home id 100L "raw-100" "summary-100"
           (Some "rollout-100")
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              phase2_succeed home token watermark (list_global home 1)
          | None -> false)
      && seed_output home id 101L "raw-101" "summary-101"
           (Some "rollout-101")
      &&
      match selection home 1 36500 with
      | [ output ] ->
          output.Db.s1_thread_id = id
          && output.s1_source_updated_at = 101L
          && selected_row home id = (1L, Some 100L)
      | _ -> false );
    ( "get_phase2_input_selection_uses_current_ranking_after_refreshes",
      let home = temp_home "selection-ranking" in
      let a = tid 1 and b = tid 2 and c = tid 3 and d = tid 4 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      && add_thread home c ~cwd:(home ^ "/workspace-c") ()
      && add_thread home d ~cwd:(home ^ "/workspace-d") ()
      && seed_output home a 100L "raw-100" "summary-100"
           (Some "rollout-a-100")
      && seed_output home b 101L "raw-101" "summary-101"
           (Some "rollout-b-101")
      && seed_output home c 99L "raw-99" "summary-99"
           (Some "rollout-c-99")
      && seed_output home d 98L "raw-98" "summary-98"
           (Some "rollout-d-98")
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              let selected = list_global home 2 in
              output_ids selected = [ b; a ]
              && phase2_succeed home token watermark selected
          | None -> false)
      && seed_output home a 102L "raw-102" "summary-102"
           (Some "rollout-a-102")
      && seed_output home c 103L "raw-103" "summary-103"
           (Some "rollout-c-103")
      && seed_output home d 104L "raw-104" "summary-104"
           (Some "rollout-d-104")
      && output_ids (selection home 2 36500) = [ c; d ] );
    ( "mark_global_phase2_job_succeeded_updates_selected_snapshot_timestamp",
      let home = temp_home "snapshot-timestamp" in
      let id = tid 1 in
      add_thread home id ()
      && seed_output home id 100L "raw-100" "summary-100"
           (Some "rollout-100")
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              phase2_succeed home token watermark (list_global home 10)
          | None -> false)
      && seed_output home id 101L "raw-101" "summary-101"
           (Some "rollout-101")
      && age_phase2_success home
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) -> (
              match list_global home 1 with
              | [ output ] ->
                  output.Db.s1_source_updated_at = 101L
                  && phase2_succeed home token watermark [ output ]
              | _ -> false)
          | None -> false)
      && output_ids (selection home 1 36500) = [ id ]
      && selected_row home id = (1L, Some 101L) );
    ( "mark_global_phase2_job_succeeded_only_marks_exact_selected_snapshots",
      let home = temp_home "snapshot-exact" in
      let id = tid 1 in
      add_thread home id ()
      && seed_output home id 100L "raw-100" "summary-100"
           (Some "rollout-100")
      && (match phase2_claimed (phase2_claim home ()) with
          | None -> false
          | Some (token, watermark) -> (
              match list_global home 10 with
              | [ output ] ->
                  output.Db.s1_source_updated_at = 100L
                  && seed_output home id 101L "raw-101" "summary-101"
                       (Some "rollout-101")
                  && phase2_succeed home token watermark [ output ]
              | _ -> false))
      && selected_row home id = (0L, None)
      &&
      match selection home 1 36500 with
      | [ output ] -> output.Db.s1_source_updated_at = 101L
      | _ -> false );
  ]

(* ---- usage / ranking windows / prune ---- *)

let usage_prune_checks =
  [
    ( "record_stage1_output_usage_updates_usage_metadata",
      let home = temp_home "record-usage" in
      let a = tid 1 and b = tid 2 and missing = tid 3 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      && seed_output home a 100L "raw a" "sum a" None
      && seed_output home b 101L "raw b" "sum b" None
      && Db.record_stage1_output_usage ~codex_home:home [ a; a; b; missing ]
         = Ok 3
      &&
      let usage id =
        match
          sql_rows (mem_db home) [ "usage_count"; "last_usage" ]
            (Printf.sprintf "FROM stage1_outputs WHERE thread_id = %s"
               (Db.sql_text id))
        with
        | [ count; last ] :: _ ->
            (Db.cell_int64 count, Db.cell_int64 last)
        | _ -> (-1L, -1L)
      in
      let count_a, last_a = usage a in
      let count_b, last_b = usage b in
      count_a = 2L && count_b = 1L && last_a = last_b && last_a > 0L );
    ( "get_phase2_input_selection_prioritizes_usage_count_then_recent_usage",
      let home = temp_home "selection-usage-priority" in
      let now = now_secs () in
      let a = tid 1 and b = tid 2 and c = tid 3 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      && add_thread home c ~cwd:(home ^ "/workspace-c") ()
      && seed_output home a (Int64.sub now (Int64.mul 3L day))
           "raw-summary-a" "summary-a" None
      && seed_output home b (Int64.sub now (Int64.mul 2L day))
           "raw-summary-b" "summary-b" None
      && seed_output home c (Int64.sub now day) "raw-summary-c"
           "summary-c" None
      && set_usage home a (Some 5L)
           (Some (Int64.sub now (Int64.mul 10L day)))
      && set_usage home b (Some 5L) (Some (Int64.sub now day))
      && set_usage home c (Some 1L) (Some (Int64.sub now 3600L))
      && output_ids (selection home 1 30) = [ b ] );
    ( "get_phase2_input_selection_excludes_stale_used_memories_but_keeps_fresh_never_used",
      let home = temp_home "selection-stale-used" in
      let now = now_secs () in
      let a = tid 1 and b = tid 2 and c = tid 3 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      && add_thread home c ~cwd:(home ^ "/workspace-c") ()
      && seed_output home a (Int64.sub now (Int64.mul 40L day))
           "raw-summary-a" "summary-a" None
      && seed_output home b (Int64.sub now (Int64.mul 2L day))
           "raw-summary-b" "summary-b" None
      && seed_output home c (Int64.sub now (Int64.mul 50L day))
           "raw-summary-c" "summary-c" None
      && set_usage home a (Some 9L)
           (Some (Int64.sub now (Int64.mul 31L day)))
      && set_usage home b None None
      && set_usage home c (Some 1L) (Some (Int64.sub now day))
      && output_ids (selection home 3 30) = [ b; c ] );
    ( "get_phase2_input_selection_prefers_recent_thread_updates_over_recent_generation",
      let home = temp_home "selection-recent-updates" in
      let older = tid 1 and newer = tid 2 in
      add_thread home older ~cwd:(home ^ "/workspace-older") ()
      && add_thread home newer ~cwd:(home ^ "/workspace-newer") ()
      && seed_output home older 100L "raw-summary-older" "summary-older"
           None
      && seed_output home newer 200L "raw-summary-newer" "summary-newer"
           None
      && mem_exec home
           (Printf.sprintf
              "UPDATE stage1_outputs SET generated_at = 300 WHERE \
               thread_id = %s; UPDATE stage1_outputs SET generated_at = \
               150 WHERE thread_id = %s;"
              (Db.sql_text older) (Db.sql_text newer))
      &&
      match selection home 1 36500 with
      | [ output ] ->
          output.Db.s1_thread_id = newer
          && output.s1_source_updated_at = 200L
      | _ -> false );
    ( "prune_stage1_outputs_for_retention_prunes_stale_unselected_rows_only",
      let home = temp_home "prune-stale" in
      let now = now_secs () in
      let stale_unused = tid 1 and stale_used = tid 2 in
      let stale_selected = tid 3 and fresh_used = tid 4 in
      add_thread home stale_unused ~cwd:(home ^ "/workspace-stale-unused")
        ()
      && add_thread home stale_used ~cwd:(home ^ "/workspace-stale-used")
           ()
      && add_thread home stale_selected
           ~cwd:(home ^ "/workspace-stale-selected") ()
      && add_thread home fresh_used ~cwd:(home ^ "/workspace-fresh-used")
           ()
      && seed_output home stale_unused
           (Int64.sub now (Int64.mul 60L day)) "raw-stale-unused"
           "stale-unused" None
      && seed_output home stale_used (Int64.sub now (Int64.mul 50L day))
           "raw-stale-used" "stale-used" None
      && seed_output home stale_selected
           (Int64.sub now (Int64.mul 45L day)) "raw-stale-selected"
           "stale-selected" None
      && seed_output home fresh_used (Int64.sub now (Int64.mul 10L day))
           "raw-fresh-used" "fresh-used" None
      && set_usage home stale_used (Some 3L)
           (Some (Int64.sub now (Int64.mul 40L day)))
      && mem_exec home
           (Printf.sprintf
              "UPDATE stage1_outputs SET selected_for_phase2 = 1, \
               selected_for_phase2_source_updated_at = \
               source_updated_at WHERE thread_id = %s;"
              (Db.sql_text stale_selected))
      && set_usage home fresh_used (Some 8L)
           (Some (Int64.sub now (Int64.mul 2L day)))
      &&
      let before_jobs =
        mem_int home "COUNT(*)" "FROM jobs WHERE kind = 'memory_stage1'"
      in
      Db.prune_stage1_outputs_for_retention ~codex_home:home
        ~max_unused_days:30 ~limit:100
      = Ok 2
      &&
      let remaining =
        sql_rows (mem_db home) [ "thread_id" ]
          "FROM stage1_outputs ORDER BY thread_id"
        |> List.map (function [ cell ] -> Db.cell_string cell | _ -> "")
      in
      remaining
      = List.sort String.compare [ fresh_used; stale_selected ]
      && mem_int home "COUNT(*)" "FROM jobs WHERE kind = 'memory_stage1'"
         = before_jobs );
    ( "prune_stage1_outputs_for_retention_respects_batch_limit",
      let home = temp_home "prune-limit" in
      let now = now_secs () in
      let a = tid 1 and b = tid 2 and c = tid 3 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      && add_thread home c ~cwd:(home ^ "/workspace-c") ()
      && seed_output home a (Int64.sub now (Int64.mul 60L day))
           "raw-stale-a" "stale-a" None
      && seed_output home b (Int64.sub now (Int64.mul 50L day))
           "raw-stale-b" "stale-b" None
      && seed_output home c (Int64.sub now (Int64.mul 40L day))
           "raw-stale-c" "stale-c" None
      && Db.prune_stage1_outputs_for_retention ~codex_home:home
           ~max_unused_days:30 ~limit:2
         = Ok 2
      && mem_int home "COUNT(*)" "FROM stage1_outputs" = 1L );
  ]

(* ---- phase2 lock / enqueue / failure ---- *)

let phase2_checks =
  [
    ( "mark_stage1_job_succeeded_enqueues_global_consolidation",
      let home = temp_home "succeed-enqueues" in
      let a = tid 1 and b = tid 2 in
      add_thread home a ~cwd:(home ^ "/workspace-a") ()
      && add_thread home b ~cwd:(home ^ "/workspace-b") ()
      && seed_output home a 100L "raw-a" "summary-a" None
      && seed_output home b 101L "raw-b" "summary-b" None
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (_, watermark) -> watermark = 101L
          | None -> false) );
    ( "phase2_global_lock_allows_only_one_fresh_runner",
      let home = temp_home "phase2-one-runner" in
      is_ok
        (Db.enqueue_global_consolidation ~codex_home:home
           ~input_watermark:200L)
      && phase2_claimed (phase2_claim home ()) <> None
      && phase2_claim home ~worker:owner_b ()
         = Ok Db.Phase2_skipped_running );
    ( "phase2_global_lock_creates_missing_job_row",
      let home = temp_home "phase2-creates-row" in
      match phase2_claimed (phase2_claim home ()) with
      | None -> false
      | Some (token, watermark) ->
          watermark = 0L
          && phase2_claim home ~worker:owner_b ()
             = Ok Db.Phase2_skipped_running
          && phase2_succeed home token 0L []
          && phase2_claim home () = Ok Db.Phase2_skipped_cooldown );
    ( "phase2_global_lock_stale_lease_allows_takeover",
      let home = temp_home "phase2-takeover" in
      is_ok
        (Db.enqueue_global_consolidation ~codex_home:home
           ~input_watermark:300L)
      && (match phase2_claimed (phase2_claim home ()) with
          | None -> false
          | Some (token_a, _) ->
              mem_exec home
                (Printf.sprintf
                   "UPDATE jobs SET lease_until = %Ld WHERE kind = %s \
                    AND job_key = %s;"
                   (Int64.sub (now_secs ()) 1L)
                   (Db.sql_text Db.job_kind_memory_consolidate_global)
                   (Db.sql_text Db.memory_consolidation_job_key))
              && (match
                    phase2_claimed (phase2_claim home ~worker:owner_b ())
                  with
                  | Some (token_b, watermark) ->
                      token_a <> token_b && watermark = 300L
                      && Db.mark_global_phase2_job_succeeded
                           ~codex_home:home ~ownership_token:token_a
                           ~completed_watermark:300L ~selected_outputs:[]
                         = Ok false
                      && phase2_succeed home token_b 300L []
                  | None -> false)) );
    ( "enqueue_global_consolidation_keeps_phase2_input_watermark_monotonic",
      let home = temp_home "enqueue-monotonic" in
      is_ok
        (Db.enqueue_global_consolidation ~codex_home:home
           ~input_watermark:500L)
      && (match phase2_claimed (phase2_claim home ()) with
          | Some (token, watermark) ->
              watermark = 500L && phase2_succeed home token 500L []
          | None -> false)
      && is_ok
           (Db.enqueue_global_consolidation ~codex_home:home
              ~input_watermark:400L)
      && age_phase2_success home
      && (match phase2_claimed (phase2_claim home ~worker:owner_b ()) with
          | Some (_, watermark) -> watermark > 500L
          | None -> false) );
    ( "phase2_failure_fallback_updates_unowned_running_job",
      let home = temp_home "phase2-failure-fallback" in
      is_ok
        (Db.enqueue_global_consolidation ~codex_home:home
           ~input_watermark:400L)
      && (match phase2_claimed (phase2_claim home ()) with
          | None -> false
          | Some (token, _) ->
              mem_exec home
                (Printf.sprintf
                   "UPDATE jobs SET ownership_token = NULL WHERE kind = \
                    %s AND job_key = %s;"
                   (Db.sql_text Db.job_kind_memory_consolidate_global)
                   (Db.sql_text Db.memory_consolidation_job_key))
              && Db.mark_global_phase2_job_failed ~codex_home:home
                   ~ownership_token:token ~error:"lost"
                   ~retry_delay_seconds:3600
                 = Ok false
              && ok_bool
                   (Db.mark_global_phase2_job_failed_if_unowned
                      ~codex_home:home ~ownership_token:token
                      ~error:"lost" ~retry_delay_seconds:3600)
              && phase2_claim home ~worker:(tid 900003) ()
                 = Ok Db.Phase2_skipped_retry_unavailable) );
  ]

(* ---- memory versions ---- *)

let version_checks =
  [
    ( "versions_isolate_jobs_outputs_and_reset_without_losing_threads",
      let home = temp_home "versions" in
      let id = tid 1 in
      let source = 1700000000L in
      let versions = [ Db.Memory_v1; Db.Memory_v2 ] in
      let claim_and_succeed version summary =
        match
          Db.try_claim_stage1_job_for_version ~codex_home:home version
            ~thread_id:id ~worker_id:id ~source_updated_at:source
            ~lease_seconds:60 ~max_running_jobs:1
        with
        | Ok (Db.Stage1_claimed { ownership_token }) ->
            ok_bool
              (Db.mark_stage1_job_succeeded_for_version ~codex_home:home
                 version ~thread_id:id ~ownership_token
                 { (Db.stage1_output_blank id) with
                   Db.s1_source_updated_at = source;
                   s1_raw_memory = "raw";
                   s1_rollout_summary = summary })
        | _ -> false
      in
      let summaries version =
        match
          Db.list_stage1_outputs_for_global_for_version ~codex_home:home
            version ~limit:10
        with
        | Ok outputs ->
            List.map (fun o -> o.Db.s1_rollout_summary) outputs
        | Error _ -> [ "<error>" ]
      in
      add_thread home id ~cwd:(home ^ "/project") ()
      && not (Sys.file_exists (Db.memories_v2_db_path ~codex_home:home))
      && List.for_all
           (fun version ->
             claim_and_succeed version
               (Db.memory_version_directory_name version))
           versions
      && List.for_all
           (fun version ->
             summaries version
             = [ Db.memory_version_directory_name version ])
           versions
      && is_ok (Runtime.delete_thread ~codex_home:home id)
      && List.for_all (fun version -> summaries version = []) versions
      && add_thread home id ~cwd:(home ^ "/project") ()
      && List.for_all
           (fun version -> claim_and_succeed version "summary")
           versions
      && is_ok (Db.clear_all_memory_data ~codex_home:home)
      && List.for_all (fun version -> summaries version = []) versions
      && (match Db.get_thread ~codex_home:home id with
          | Ok (Some _) -> true
          | _ -> false)
      && Db.clear_memory_data_in_sqlite_home ~codex_home:home = Ok true );
  ]

let checks =
  claim_checks @ delete_no_output_checks @ list_selection_checks
  @ usage_prune_checks @ phase2_checks @ version_checks

let check_count = List.length checks
