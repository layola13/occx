(* Shallow-pin deepening round 24 (2026-12-25), protocol line:
   executable semantic 1:1 pins for 41 Registered_semantics
   cases completing runtime/threads.rs (31) and
   runtime/projects_tests.rs (10). Each check is named by its
   upstream test fn and transcribes that test's assertion
   semantics against Codex_state_threads_projects_runtime over
   the real state/logs/goals/queue SQLite databases (EXPLAIN
   QUERY PLAN index assertions included). Modelled deltas, as
   in prior rounds: async surfaces are their synchronous
   bodies -- concurrent upstream calls run sequentially, each
   statement still atomic in SQLite; generated UUIDs are fixed
   stable ids except where upstream mints (project ids,
   ThreadId::default), which stay minted; a closed
   diagnostic-logs pool is the runtime handle's flag; direct
   SQL in pins mirrors the upstream tests' own sqlx
   setup/assertion queries. ococ overlap registered only: ococ
   has no codex state threads/projects surface; nothing
   reused. *)

module Db = Codex_state_db
module Rt = Codex_state_threads_projects_runtime
module Workers = Codex_state_runtime_workers
module Stores = Codex_state_runtime_record_stores
module Engine = Codex_state_goals_logs_queue_runtime
module Proto = Codex_protocol_types
module R = Codex_rollout

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto24-tp-%s-%d-%d" label (Unix.getpid ())
         !counter)
  in
  R.mkdir_p dir;
  dir

let tid n = Printf.sprintf "00000000-0000-0000-0000-%012d" n
let pin name f = (name, try f () with _ -> false)
let must = function Ok value -> value | Error e -> failwith e
let is_ok = function Ok _ -> true | Error _ -> false
let ok_bool = function Ok true -> true | _ -> false

let runtime_of home =
  must (Rt.init ~codex_home:home ~provider:"test-provider")

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let state_db home = Db.db_path ~codex_home:home Db.Db_state
let logs_db home = Db.db_path ~codex_home:home Db.Db_logs

let sql_exec db sql = is_ok (Db.exec_sql db sql)

let sql_int db expr rest =
  match Db.query db [ expr ] rest with
  | Ok ([ cell ] :: _) -> Db.cell_int64 cell
  | _ -> -1L

let state_int home expr rest = sql_int (state_db home) expr rest

(* test_support::test_thread_metadata *)
let test_metadata home id cwd =
  let now_ms = 1_700_000_000_000L in
  Rt.metadata_of_base
    {
      Db.id;
      Db.rollout_path = home ^ "/rollout-" ^ id ^ ".jsonl";
      Db.created_at = 1_700_000_000L;
      Db.updated_at = 1_700_000_000L;
      Db.recency_at = 1_700_000_000L;
      Db.created_at_ms = now_ms;
      Db.updated_at_ms = now_ms;
      Db.recency_at_ms = now_ms;
      Db.source = "cli";
      Db.history_mode = "legacy";
      Db.thread_source = None;
      Db.agent_nickname = None;
      Db.agent_role = None;
      Db.agent_path = None;
      Db.originator = None;
      Db.creator_user_id = None;
      Db.creator_account_id = None;
      Db.attached_thread_parent_id = None;
      Db.model_provider = "test-provider";
      Db.model = Some "gpt-5";
      Db.reasoning_effort = Some "medium";
      Db.cwd;
      Db.title = "";
      Db.name = None;
      Db.sandbox_policy = Db.read_only_sandbox_policy_json;
      Db.approval_mode = "on-request";
      Db.tokens_used = 0L;
      Db.has_user_event = true;
      Db.archived = false;
      Db.archived_at = None;
      Db.first_user_message = Some "hello";
      Db.preview = Some "hello";
      Db.cli_version = Some "0.0.0";
      Db.memory_mode = None;
      Db.git_sha = None;
      Db.git_branch = None;
      Db.git_origin_url = None;
    }

(* ThreadMetadataBuilder::new(..).build(provider) *)
let builder_metadata id rollout_path created_at_ms source =
  let base =
    Db.builder_build ~rollout_path ~created_at_ms ~source None
      ~default_provider:"test-provider"
  in
  Rt.metadata_of_base { base with Db.id; Db.cwd = "" }

let with_base metadata f = { metadata with Rt.base = f metadata.Rt.base }
let map_base f metadata = with_base metadata f

let set_times metadata ~created_ms ~updated_ms ~recency_ms =
  with_base metadata (fun base ->
      {
        base with
        Db.created_at = Int64.div created_ms 1000L;
        Db.updated_at = Int64.div updated_ms 1000L;
        Db.recency_at = Int64.div recency_ms 1000L;
        Db.created_at_ms = created_ms;
        Db.updated_at_ms = updated_ms;
        Db.recency_at_ms = recency_ms;
      })

let get_exn runtime id =
  match must (Rt.get_thread runtime id) with
  | Some metadata -> metadata
  | None -> failwith ("thread missing: " ^ id)

let filters ?included ?(archived = false) ?(sources = []) ?providers ?cwds
    ?(section : string option option = None)
    ?(project : string option option = None)
    ?(anchor : Workers.thread_anchor option = None) ~sort ~dir () =
  {
    Workers.included_thread_ids = included;
    Workers.archived_only = archived;
    Workers.allowed_sources = sources;
    Workers.model_providers = providers;
    Workers.cwd_filters = cwds;
    Workers.section = section;
    Workers.project_id = project;
    Workers.anchor = anchor;
    Workers.sort_key = sort;
    Workers.sort_direction = dir;
    Workers.search_term = None;
  }

let page_ids page =
  List.map (fun metadata -> metadata.Rt.base.Db.id) page.Rt.page_items

let anchor ts id =
  { Workers.anchor_ts_millis = ts; Workers.anchor_id = id }

let session_meta_item id ?memory_mode ?git () =
  R.Item_session_meta
    {
      Proto.meta =
        {
          (Proto.session_meta_default ()) with
          Proto.session_id = id;
          Proto.id;
          Proto.source = Proto.Source_cli;
          Proto.memory_mode;
        };
      Proto.git;
    }

let now_ms () = Db.now_ms ()

(* ---- threads: upsert / history mode / attached / archived ---- *)

let thread_checks_a =
  [
    pin "upsert_thread_keeps_creation_memory_mode_for_existing_rows"
      (fun () ->
        let home = temp_home "creation-memory" in
        let runtime = runtime_of home in
        let id = tid 123 in
        let metadata = test_metadata home id home in
        is_ok
          (Rt.upsert_thread_with_creation_memory_mode runtime metadata
             (Some "disabled"))
        && Rt.get_thread_memory_mode runtime id = Ok (Some "disabled")
        && is_ok
             (Rt.upsert_thread runtime
                (with_base metadata (fun base ->
                     { base with Db.title = "updated title" })))
        && Rt.get_thread_memory_mode runtime id = Ok (Some "disabled"));
    pin "thread_metadata_history_mode_does_not_downgrade" (fun () ->
        let home = temp_home "history-mode" in
        let runtime = runtime_of home in
        let id = tid 124 in
        let metadata = test_metadata home id home in
        is_ok (Rt.upsert_thread runtime metadata)
        && ok_bool (Rt.mark_thread_paginated runtime id None)
        && (get_exn runtime id).Rt.base.Db.history_mode = "paginated"
        &&
        let stale =
          with_base (get_exn runtime id) (fun base ->
              { base with Db.history_mode = "legacy" })
        in
        is_ok (Rt.upsert_thread runtime stale)
        && (get_exn runtime id).Rt.base.Db.history_mode = "paginated");
    pin "attached_thread_discovery_preserves_parent_lifecycle_and_cwd"
      (fun () ->
        let home = temp_home "attached" in
        let runtime = runtime_of home in
        let parent = tid 910001 in
        let child = tid 910002 in
        let parent_metadata =
          with_base (test_metadata home parent home) (fun base ->
              {
                base with
                Db.preview = Some "parent";
                Db.title = "shared title";
              })
        in
        let child_cwd = home ^ "/original" in
        let child_metadata =
          test_metadata home child child_cwd
          |> (fun m ->
               with_base m (fun base ->
                   {
                     base with
                     Db.attached_thread_parent_id = Some parent;
                     Db.preview = Some "saved child";
                     Db.title = "shared title";
                   }))
          |> set_times ~created_ms:1_700_000_005_000L
               ~updated_ms:1_700_000_005_000L
               ~recency_ms:1_700_000_000_000L
        in
        is_ok (Rt.upsert_thread runtime parent_metadata)
        && ok_bool (Rt.insert_thread_if_absent runtime child_metadata)
        && (match
              must
                (Rt.find_thread_by_exact_title runtime
                   ~title:"shared title" ~allowed_sources:[]
                   ~model_providers:None ~archived_only:false ~cwd:None)
            with
            | Some found -> found.Rt.base.Db.id = parent
            | None -> false)
        &&
        let ids =
          must
            (Rt.list_thread_ids runtime ~limit:1 ~anchor:None
               ~sort_key:Workers.Sort_updated_at ~allowed_sources:[]
               ~model_providers:None ~archived_only:false)
        in
        List.length ids = 1
        && List.hd ids <> child
        && is_ok
             (Rt.upsert_thread runtime
                (with_base parent_metadata (fun base ->
                     { base with Db.cwd = home ^ "/moved" })))
        && is_ok
             (Rt.mark_archived runtime parent
                ~rollout_path:parent_metadata.Rt.base.Db.rollout_path
                ~archived_at:(Int64.div (now_ms ()) 1000L))
        &&
        let saved =
          must
            (Rt.list_threads_by_relation runtime ~page_size:10
               (Workers.Attached_threads_of parent)
               (filters ~sort:Workers.Sort_created_at ~dir:Workers.Sort_desc
                  ()))
        in
        List.map
          (fun m -> (m.Rt.base.Db.id, m.Rt.base.Db.cwd))
          saved.Rt.page_items
        = [ (child, child_cwd) ]);
    pin "archived_threads_without_previews_remain_listed" (fun () ->
        let home = temp_home "archived-preview" in
        let runtime = runtime_of home in
        let id = tid 45 in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              {
                base with
                Db.preview = Some "";
                Db.first_user_message = None;
              })
        in
        let list archived =
          must
            (Rt.list_threads runtime ~page_size:10
               (filters ~archived ~sort:Workers.Sort_created_at
                  ~dir:Workers.Sort_desc ()))
        in
        is_ok (Rt.upsert_thread runtime metadata)
        && (list false).Rt.page_items = []
        && is_ok
             (Rt.mark_archived runtime id
                ~rollout_path:metadata.Rt.base.Db.rollout_path
                ~archived_at:(Int64.div (now_ms ()) 1000L))
        &&
        let archived_page = list true in
        page_ids archived_page = [ id ]
        && archived_page.Rt.page_next_anchor = None
        && (list false).Rt.page_items = []);
    pin "list_threads_filters_sections_before_recency_pagination_and_uses_index"
      (fun () ->
        let home = temp_home "sections" in
        let runtime = runtime_of home in
        let oldest_pinned = tid 41 in
        let newest_unpinned = tid 42 in
        let newest_pinned = tid 43 in
        let oldest_unpinned = tid 44 in
        let pinned = Rt.pinned_thread_section_id in
        let seed id recency_secs section =
          let metadata =
            test_metadata home id home
            |> set_times ~created_ms:1_700_000_000_000L
                 ~updated_ms:1_700_000_000_000L
                 ~recency_ms:(Int64.mul recency_secs 1000L)
          in
          let metadata =
            if id = oldest_pinned then
              with_base metadata (fun base ->
                  {
                    base with
                    Db.preview = Some "";
                    Db.first_user_message = None;
                  })
            else metadata
          in
          let metadata =
            {
              metadata with
              Rt.section =
                Option.map
                  (fun section_id ->
                    {
                      Rt.section_id;
                      Rt.section_name = Some Rt.pinned_thread_section_name;
                      Rt.section_appearance = None;
                    })
                  section;
            }
          in
          is_ok (Rt.upsert_thread runtime metadata)
        in
        seed oldest_pinned 1_700_000_001L (Some pinned)
        && seed newest_unpinned 1_700_000_003L None
        && seed newest_pinned 1_700_000_002L (Some pinned)
        && seed oldest_unpinned 1_700_000_000L None
        &&
        let list anchor section =
          must
            (Rt.list_threads runtime ~page_size:10
               (filters ~anchor ~section ~sort:Workers.Sort_recency_at
                  ~dir:Workers.Sort_desc ()))
        in
        let first_page =
          must
            (Rt.list_threads runtime ~page_size:1
               (filters ~section:(Some (Some pinned))
                  ~sort:Workers.Sort_recency_at ~dir:Workers.Sort_desc ()))
        in
        page_ids first_page = [ newest_pinned ]
        && (match first_page.Rt.page_items with
            | [ item ] ->
                item.Rt.section
                = Some
                    {
                      Rt.section_id = pinned;
                      Rt.section_name = Some Rt.pinned_thread_section_name;
                      Rt.section_appearance = None;
                    }
            | _ -> false)
        &&
        let second_page =
          must
            (Rt.list_threads runtime ~page_size:1
               (filters ~anchor:first_page.Rt.page_next_anchor
                  ~section:(Some (Some pinned))
                  ~sort:Workers.Sort_recency_at ~dir:Workers.Sort_desc ()))
        in
        page_ids second_page = [ oldest_pinned ]
        && second_page.Rt.page_next_anchor = None
        && page_ids (list None (Some None))
           = [ newest_unpinned; oldest_unpinned ]
        && page_ids (list None None)
           = [ newest_unpinned; newest_pinned; oldest_unpinned ]
        &&
        let details =
          must
            (Rt.explain_list_threads runtime
               (filters ~section:(Some (Some pinned))
                  ~sort:Workers.Sort_recency_at ~dir:Workers.Sort_desc ())
               None 2)
        in
        List.exists
          (fun detail ->
            contains detail "idx_threads_section_recency_at_ms")
          details
        && not
             (List.exists (fun detail -> contains detail "TEMP B-TREE")
                details));
    pin "section_position_listing_uses_stable_indexed_keyset_pagination"
      (fun () ->
        let home = temp_home "section-position" in
        let runtime = runtime_of home in
        let custom = "01984de2-8f74-7c91-a3b2-5c5e937cf317" in
        let first = tid 61 in
        let tied = tid 62 in
        let last = tid 63 in
        sql_exec (state_db home)
          (Printf.sprintf
             "INSERT INTO thread_sections (id, name) VALUES (%s, %s);"
             (Db.sql_text custom) (Db.sql_text "Custom section"))
        &&
        let seed id position =
          let metadata = test_metadata home id home in
          let metadata =
            if id = tied then
              with_base metadata (fun base ->
                  {
                    base with
                    Db.preview = Some "";
                    Db.first_user_message = None;
                  })
            else metadata
          in
          let metadata =
            {
              metadata with
              Rt.section =
                Some
                  {
                    Rt.section_id = custom;
                    Rt.section_name = Some "Custom section";
                    Rt.section_appearance = None;
                  };
              Rt.section_position = Some position;
              Rt.section_entered_at_ms =
                Some metadata.Rt.base.Db.updated_at_ms;
            }
          in
          is_ok (Rt.upsert_thread runtime metadata)
        in
        seed first 1_000_000L && seed tied 1_000_000L
        && seed last 2_000_000L
        &&
        let page anchor =
          must
            (Rt.list_threads runtime ~page_size:1
               (filters ~anchor ~section:(Some (Some custom))
                  ~sort:Workers.Sort_section_position ~dir:Workers.Sort_asc
                  ()))
        in
        let first_page = page None in
        let second_page = page first_page.Rt.page_next_anchor in
        let third_page = page second_page.Rt.page_next_anchor in
        page_ids first_page @ page_ids second_page @ page_ids third_page
        = [ first; tied; last ]
        && third_page.Rt.page_next_anchor = None
        &&
        let details =
          must
            (Rt.explain_list_threads runtime
               (filters ~section:(Some (Some custom))
                  ~sort:Workers.Sort_section_position ~dir:Workers.Sort_asc
                  ())
               None 2)
        in
        List.exists
          (fun detail -> contains detail "idx_threads_section_position")
          details
        && not
             (List.exists (fun detail -> contains detail "TEMP B-TREE")
                details));
  ]

(* ---- threads: delete / listing order, filters, indexes ---- *)

let seed_cleanup_state home runtime thread_id child_id =
  is_ok
    (Rt.upsert_thread_spawn_edge runtime ~parent_thread_id:thread_id
       ~child_thread_id:child_id ~status:"closed")
  && is_ok
       (Engine.replace_thread_goal ~codex_home:home thread_id
          ~objective:"test goal" ~status:Db.Goal_active ~token_budget:None)
  && sql_exec (logs_db home)
       (Printf.sprintf
          "INSERT INTO logs (ts, ts_nanos, level, target, \
           feedback_log_body, thread_id) VALUES (1, 0, 'INFO', 'test', \
           'feedback log', %s);"
          (Db.sql_text thread_id))

let cleanup_state_gone home runtime thread_id =
  state_int home "COUNT(*)"
    (Printf.sprintf
       "FROM thread_spawn_edges WHERE parent_thread_id = %s OR \
        child_thread_id = %s"
       (Db.sql_text thread_id) (Db.sql_text thread_id))
  = 0L
  && Engine.get_thread_goal ~codex_home:home thread_id = Ok None
  &&
  match
    Engine.query_logs ~codex_home:home
      { Db.log_query_default with Db.query_thread_ids = [ thread_id ] }
  with
  | Ok [] -> true
  | _ -> false
  && ignore runtime = ()

let thread_checks_b =
  [
    pin "delete_thread_cleans_associated_state" (fun () ->
        let home = temp_home "delete-clean" in
        let runtime = runtime_of home in
        let id = tid 401 in
        let child = tid 402 in
        is_ok (Rt.upsert_thread runtime (test_metadata home id home))
        && seed_cleanup_state home runtime id child
        && sql_exec (state_db home)
             (Printf.sprintf
                "INSERT INTO thread_dynamic_tools (thread_id, position, \
                 name, description, input_schema) VALUES (%s, 0, \
                 'test_tool', 'test dynamic tool', '{}');"
                (Db.sql_text id))
        && Rt.delete_threads_strict runtime [ id; child ] = Ok 1
        && Rt.get_thread runtime id = Ok None
        && state_int home "COUNT(*)"
             ("FROM thread_dynamic_tools WHERE thread_id = "
              ^ Db.sql_text id)
           = 0L
        && cleanup_state_gone home runtime id
        &&
        let missing = tid 403 in
        let missing_child = tid 404 in
        seed_cleanup_state home runtime missing missing_child
        && Rt.delete_thread runtime missing = Ok 0
        && cleanup_state_gone home runtime missing);
    pin "delete_thread_keeps_retry_graph_on_cleanup_failure" (fun () ->
        let home = temp_home "delete-retry" in
        let runtime = runtime_of home in
        let id = tid 405 in
        let child = tid 406 in
        is_ok (Rt.upsert_thread runtime (test_metadata home id home))
        && seed_cleanup_state home runtime id child
        && (Rt.close_diagnostic_logs runtime;
            true)
        && not (is_ok (Rt.delete_thread runtime id))
        && (match Rt.get_thread runtime id with
            | Ok (Some _) -> true
            | _ -> false)
        && Rt.list_thread_spawn_descendants runtime id = Ok [ child ]);
    pin "list_threads_updated_after_returns_oldest_changes_first" (fun () ->
        let home = temp_home "updated-after" in
        let runtime = runtime_of home in
        let older = tid 1 in
        let middle = tid 2 in
        let newer = tid 3 in
        let seed id updated_ms =
          let metadata =
            test_metadata home id home
            |> set_times ~created_ms:1_700_000_000_000L ~updated_ms
                 ~recency_ms:1_700_000_000_000L
          in
          is_ok (Rt.upsert_thread runtime metadata)
        in
        seed older 1_700_000_100_000L
        && seed newer 1_700_000_200_000L
        && seed middle 1_700_000_200_000L
        &&
        let page anchor =
          must
            (Rt.list_threads runtime ~page_size:1
               (filters ~anchor ~providers:[ "test-provider" ]
                  ~sort:Workers.Sort_updated_at ~dir:Workers.Sort_asc ()))
        in
        let first_page = page (Some (anchor 1_700_000_100_000L None)) in
        page_ids first_page = [ newer ]
        && first_page.Rt.page_next_anchor
           = Some (anchor 1_700_000_200_000L (Some newer))
        &&
        let second_page = page first_page.Rt.page_next_anchor in
        page_ids second_page = [ middle ]
        && second_page.Rt.page_next_anchor = None);
    pin "list_threads_filters_by_cwd" (fun () ->
        let home = temp_home "cwd-filter" in
        let runtime = runtime_of home in
        let first = tid 101 in
        let second = tid 102 in
        let other = tid 103 in
        let first_cwd = home ^ "/first" in
        let second_cwd = home ^ "/second" in
        let seed id cwd updated_ms =
          let metadata =
            test_metadata home id cwd
            |> set_times ~created_ms:1_700_000_300_000L ~updated_ms
                 ~recency_ms:1_700_000_000_000L
          in
          is_ok (Rt.upsert_thread runtime metadata)
        in
        seed first first_cwd 1_700_000_100_000L
        && seed second second_cwd 1_700_000_300_000L
        && seed other (home ^ "/other") 1_700_000_500_000L
        &&
        let cwds = [ first_cwd; second_cwd ] in
        let page page_size anchor cwds sort =
          must
            (Rt.list_threads runtime ~page_size
               (filters ~anchor ~cwds ~sort
                  ~dir:Workers.Sort_desc ()))
        in
        let first_page = page 1 None cwds Workers.Sort_updated_at in
        page_ids first_page = [ second ]
        && first_page.Rt.page_next_anchor
           = Some (anchor 1_700_000_300_000L (Some second))
        &&
        let second_page =
          page 1 first_page.Rt.page_next_anchor cwds Workers.Sort_updated_at
        in
        page_ids second_page = [ first ]
        && second_page.Rt.page_next_anchor = None
        && (page 10 None [] Workers.Sort_updated_at).Rt.page_items = []
        && ok_bool (Rt.touch_thread_updated_at runtime first (now_ms ()))
        && ok_bool (Rt.touch_thread_recency_at runtime first (now_ms ()))
        &&
        let continuation =
          page 1
            (Some (anchor 1_700_000_300_000L (Some second)))
            cwds Workers.Sort_created_at
        in
        page_ids continuation = [ first ]
        && continuation.Rt.page_next_anchor = None);
    pin "included_thread_ids_use_primary_key_lookups_across_scopes"
      (fun () ->
        let home = temp_home "included-ids" in
        let runtime = runtime_of home in
        let ids = List.init 100 (fun i -> tid (920000 + i)) in
        let custom = "01984de2-8f74-7c91-a3b2-5c5e937cf317" in
        let options =
          filters ~included:ids ~cwds:[ home ]
            ~section:(Some (Some custom)) ~project:(Some (Some "project"))
            ~sort:Workers.Sort_section_position ~dir:Workers.Sort_asc ()
        in
        List.for_all
          (fun relation ->
            let details =
              must (Rt.explain_list_threads runtime options relation 2)
            in
            List.exists
              (fun detail ->
                contains detail "SEARCH main.threads"
                && contains detail "(id=?)")
              details
            &&
            match relation with
            | None -> true
            | Some _ ->
                List.for_all
                  (fun edge ->
                    List.exists
                      (fun detail ->
                        contains detail ("SEARCH " ^ edge ^ " ")
                        && contains detail "child_thread_id=?")
                      details)
                  [ "listed_edge"; "edge" ])
          [ None; Some (Workers.Descendants_of (List.hd ids)) ]);
    pin "list_threads_uses_indexes_matching_cwd_filters" (fun () ->
        let home = temp_home "cwd-indexes" in
        let runtime = runtime_of home in
        let cwd_filters = [ "/workspace/one"; "/workspace/two" ] in
        let anchor_value = anchor 1_700_000_000_000L (Some (tid 930001)) in
        List.for_all
          (fun (sort, visible_index, cwd_index, timestamp_column) ->
            List.for_all
              (fun (cwds, anchor_opt, expected_index, expect_temp_sort) ->
                let details =
                  must
                    (Rt.explain_list_threads runtime
                       (filters ?cwds ~anchor:anchor_opt
                          ~providers:[ "test-provider" ] ~sort
                          ~dir:Workers.Sort_desc ())
                       None 201)
                in
                List.exists
                  (fun detail -> contains detail expected_index)
                  details
                && (if anchor_opt <> None && cwds = None then
                      List.exists
                        (fun detail ->
                          contains detail (timestamp_column ^ "<?"))
                        details
                    else true)
                &&
                let expect_tie_sort =
                  (sort = Workers.Sort_created_at
                   || sort = Workers.Sort_updated_at)
                  && cwds = None
                in
                (if expect_tie_sort then
                   List.exists
                     (fun detail ->
                       (* system sqlite3 wording for the same
                          tie-sort plan upstream's bundled SQLite
                          calls LAST TERM *)
                       contains detail "TEMP B-TREE FOR LAST TERM OF ORDER BY"
                       || contains detail
                            "TEMP B-TREE FOR RIGHT PART OF ORDER BY")
                     details
                 else true)
                && List.exists
                     (fun detail -> contains detail "TEMP B-TREE")
                     details
                   = (expect_temp_sort || expect_tie_sort))
              [
                (None, None, visible_index, false);
                (None, Some anchor_value, visible_index, false);
                (Some [ List.hd cwd_filters ], None, cwd_index, false);
                (Some cwd_filters, None, "idx_threads_archived_cwd_", true);
                (Some cwd_filters, Some anchor_value, cwd_index, true);
              ])
          [
            ( Workers.Sort_created_at,
              "idx_threads_visible_created_at_ms",
              "idx_threads_archived_cwd_created_at_ms",
              "created_at_ms" );
            ( Workers.Sort_updated_at,
              "idx_threads_visible_updated_at_ms",
              "idx_threads_archived_cwd_updated_at_ms",
              "updated_at_ms" );
            ( Workers.Sort_recency_at,
              "idx_threads_visible_recency_at_ms",
              "idx_threads_archived_cwd_recency_at_ms",
              "recency_at_ms" );
          ]);
    pin "default_sidebar_listing_uses_the_interactive_timestamp_index"
      (fun () ->
        let home = temp_home "sidebar-index" in
        let runtime = runtime_of home in
        let allowed_sources =
          [ "vscode"; "{\"custom\":\"chatgpt\"}"; "cli";
            "{\"custom\":\"atlas\"}" ]
        in
        let details =
          must
            (Rt.explain_list_threads runtime
               (filters ~sources:allowed_sources
                  ~providers:[ "test-provider" ]
                  ~sort:Workers.Sort_updated_at ~dir:Workers.Sort_desc ())
               None 56)
        in
        List.exists
          (fun detail ->
            contains detail "idx_threads_interactive_updated_at_ms")
          details);
    pin "archived_thread_pages_use_ordered_indexes_without_sorting"
      (fun () ->
        let home = temp_home "archive-indexes" in
        let runtime = runtime_of home in
        let anchor_value = anchor 1_700_000_000_000L (Some (tid 930002)) in
        List.for_all
          (fun (sort, expected_index) ->
            List.for_all
              (fun dir ->
                List.for_all
                  (fun anchor_opt ->
                    let details =
                      must
                        (Rt.explain_list_threads runtime
                           (filters ~archived:true ~anchor:anchor_opt ~sort
                              ~dir ())
                           None 2)
                    in
                    List.exists
                      (fun detail -> contains detail expected_index)
                      details
                    && not
                         (List.exists
                            (fun detail -> contains detail "TEMP B-TREE")
                            details))
                  [ None; Some anchor_value ])
              [ Workers.Sort_asc; Workers.Sort_desc ])
          [
            (Workers.Sort_created_at, "idx_threads_archive_created_at_ms");
            (Workers.Sort_updated_at, "idx_threads_archive_updated_at_ms");
            (Workers.Sort_recency_at, "idx_threads_archive_recency_at_ms");
          ]);
    pin "list_threads_by_relation_filters_spawn_graph_with_keyset_pagination"
      (fun () ->
        let home = temp_home "relation" in
        let runtime = runtime_of home in
        let parent = tid 940001 in
        let first_child = tid 1 in
        let second_child = tid 2 in
        let grandchild = tid 940002 in
        let seed id created_ms =
          let metadata =
            test_metadata home id home
            |> set_times ~created_ms ~updated_ms:created_ms
                 ~recency_ms:1_700_000_000_000L
          in
          let metadata =
            if id = first_child then
              with_base metadata (fun base ->
                  {
                    base with
                    Db.preview = None;
                    Db.first_user_message = None;
                  })
            else metadata
          in
          is_ok (Rt.upsert_thread runtime metadata)
        in
        seed parent 1_700_000_000_000L
        && seed first_child 1_700_000_200_000L
        && seed second_child 1_700_000_200_000L
        && seed grandchild 1_700_000_300_000L
        && is_ok
             (Rt.upsert_thread_spawn_edge runtime ~parent_thread_id:parent
                ~child_thread_id:first_child ~status:"open")
        && is_ok
             (Rt.upsert_thread_spawn_edge runtime ~parent_thread_id:parent
                ~child_thread_id:second_child ~status:"closed")
        && is_ok
             (Rt.upsert_thread_spawn_edge runtime
                ~parent_thread_id:first_child ~child_thread_id:grandchild
                ~status:"open")
        &&
        let options anchor_opt =
          filters ~anchor:anchor_opt ~sort:Workers.Sort_created_at
            ~dir:Workers.Sort_desc ()
        in
        let details =
          must
            (Rt.explain_list_threads runtime (options None)
               (Some (Workers.Descendants_of parent)) 10)
        in
        List.exists
          (fun detail ->
            contains detail "idx_thread_spawn_edges_parent_status")
          details
        &&
        let global_page =
          must (Rt.list_threads runtime ~page_size:10 (options None))
        in
        not (List.mem first_child (page_ids global_page))
        &&
        let first_page =
          must
            (Rt.list_threads_by_parent runtime ~page_size:1 parent
               (options None))
        in
        let second_page =
          must
            (Rt.list_threads_by_parent runtime ~page_size:1 parent
               (options first_page.Rt.page_next_anchor))
        in
        page_ids first_page = [ second_child ]
        && page_ids second_page = [ first_child ]
        && second_page.Rt.page_next_anchor = None
        &&
        let descendants page_size anchor_opt =
          must
            (Rt.list_threads_by_relation runtime ~page_size
               (Workers.Descendants_of parent) (options anchor_opt))
        in
        let first_descendant_page = descendants 2 None in
        let second_descendant_page =
          descendants 2 first_descendant_page.Rt.page_next_anchor
        in
        page_ids first_descendant_page = [ grandchild; second_child ]
        && page_ids second_descendant_page = [ first_child ]
        && List.sort compare first_descendant_page.Rt.page_parent_thread_ids
           = List.sort compare
               [ (grandchild, first_child); (second_child, parent) ]
        && second_descendant_page.Rt.page_parent_thread_ids
           = [ (first_child, parent) ]
        && second_descendant_page.Rt.page_next_anchor = None
        && is_ok
             (Rt.upsert_thread_spawn_edge runtime
                ~parent_thread_id:grandchild ~child_thread_id:parent
                ~status:"open")
        && page_ids (descendants 10 None)
           = [ grandchild; second_child; first_child ]);
  ]

(* ---- threads: apply_rollout_items / git / preview / touches ---- *)

let thread_checks_c =
  [
    pin "apply_rollout_items_restores_memory_mode_from_session_meta"
      (fun () ->
        let home = temp_home "apply-memory" in
        let runtime = runtime_of home in
        let id = tid 456 in
        let metadata = test_metadata home id home in
        is_ok (Rt.upsert_thread runtime metadata)
        &&
        let seed =
          builder_metadata id metadata.Rt.base.Db.rollout_path
            metadata.Rt.base.Db.created_at_ms "cli"
        in
        is_ok
          (Rt.apply_rollout_items runtime seed
             [ session_meta_item id ~memory_mode:"polluted" () ]
             ~new_thread_memory_mode:None ~updated_at_override_ms:None)
        && Rt.get_thread_memory_mode runtime id = Ok (Some "polluted"));
    pin
      "apply_rollout_items_preserves_existing_git_branch_and_fills_missing_git_fields"
      (fun () ->
        let home = temp_home "apply-git" in
        let runtime = runtime_of home in
        let id = tid 457 in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              { base with Db.git_branch = Some "sqlite-branch" })
        in
        is_ok (Rt.upsert_thread runtime metadata)
        &&
        let seed =
          builder_metadata id metadata.Rt.base.Db.rollout_path
            metadata.Rt.base.Db.created_at_ms "cli"
        in
        let git =
          {
            Proto.commit_hash = Some "rollout-sha";
            Proto.branch = Some "rollout-branch";
            Proto.repository_url = Some "git@example.com:openai/codex.git";
          }
        in
        is_ok
          (Rt.apply_rollout_items runtime seed
             [ session_meta_item id ~git () ]
             ~new_thread_memory_mode:None ~updated_at_override_ms:None)
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.git_sha = Some "rollout-sha"
        && persisted.Db.git_branch = Some "sqlite-branch"
        && persisted.Db.git_origin_url
           = Some "git@example.com:openai/codex.git");
    pin "upsert_thread_preserves_existing_git_and_originator_atomically"
      (fun () ->
        let home = temp_home "upsert-git-originator" in
        let runtime = runtime_of home in
        let id = tid 458 in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              {
                base with
                Db.git_sha = Some "sqlite-sha";
                Db.git_branch = Some "sqlite-branch";
                Db.git_origin_url =
                  Some "git@example.com:openai/codex.git";
              })
        in
        is_ok (Rt.upsert_thread runtime metadata)
        &&
        let rollout_metadata =
          with_base metadata (fun base ->
              {
                base with
                Db.originator = Some "recorded_client";
                Db.creator_user_id = Some "creator-user";
                Db.creator_account_id = Some "creator-account";
                Db.git_sha = Some "rollout-sha";
                Db.git_branch = Some "rollout-branch";
                Db.git_origin_url = Some "https://example.com/repo.git";
              })
        in
        is_ok (Rt.upsert_thread runtime rollout_metadata)
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.originator = Some "recorded_client"
        && persisted.Db.git_sha = Some "sqlite-sha"
        && persisted.Db.git_branch = Some "sqlite-branch"
        && persisted.Db.git_origin_url
           = Some "git@example.com:openai/codex.git"
        && List.for_all
             (fun incoming ->
               let incoming_metadata =
                 with_base rollout_metadata (fun base ->
                     {
                       base with
                       Db.originator = incoming;
                       Db.creator_user_id = incoming;
                       Db.creator_account_id = incoming;
                     })
               in
               is_ok (Rt.upsert_thread runtime incoming_metadata)
               &&
               let persisted = (get_exn runtime id).Rt.base in
               persisted.Db.originator = Some "recorded_client"
               && persisted.Db.creator_user_id = Some "creator-user"
               && persisted.Db.creator_account_id = Some "creator-account")
             [ None; Some "resume_client" ]);
    pin "upsert_thread_preserves_existing_preview_when_incoming_preview_is_empty"
      (fun () ->
        let home = temp_home "upsert-preview" in
        let runtime = runtime_of home in
        let id = tid 459 in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              {
                base with
                Db.first_user_message = None;
                Db.preview = Some "migrated goal preview";
              })
        in
        is_ok (Rt.upsert_thread runtime metadata)
        && is_ok
             (Rt.upsert_thread runtime
                (with_base metadata (fun base ->
                     { base with Db.preview = None })))
        && (get_exn runtime id).Rt.base.Db.preview
           = Some "migrated goal preview");
    pin "set_thread_preview_if_empty_only_fills_blank_preview" (fun () ->
        let home = temp_home "set-preview" in
        let runtime = runtime_of home in
        let id = tid 460 in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              {
                base with
                Db.first_user_message = None;
                Db.preview = None;
              })
        in
        is_ok (Rt.upsert_thread runtime metadata)
        && Rt.set_thread_preview_if_empty runtime id "  " = Ok false
        && Rt.set_thread_preview_if_empty runtime id "  goal preview  "
           = Ok true
        && Rt.set_thread_preview_if_empty runtime id "new preview"
           = Ok false
        && (get_exn runtime id).Rt.base.Db.preview = Some "goal preview");
    pin "update_thread_git_info_preserves_newer_non_git_metadata" (fun () ->
        let home = temp_home "git-preserves" in
        let runtime = runtime_of home in
        let id = tid 789 in
        is_ok (Rt.upsert_thread runtime (test_metadata home id home))
        && sql_exec (state_db home)
             (Printf.sprintf
                "UPDATE threads SET updated_at = 1700000100, \
                 updated_at_ms = 1700000100000, tokens_used = 123, \
                 first_user_message = 'newer preview', preview = 'newer \
                 preview' WHERE id = %s;"
                (Db.sql_text id))
        && Rt.update_thread_git_info runtime id
             ~git_sha:(Some (Some "abc123"))
             ~git_branch:(Some (Some "feature/branch"))
             ~git_origin_url:
               (Some (Some "git@example.com:openai/codex.git"))
           = Ok true
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.tokens_used = 123L
        && persisted.Db.first_user_message = Some "newer preview"
        && persisted.Db.preview = Some "newer preview"
        && persisted.Db.updated_at_ms = 1_700_000_100_000L
        && persisted.Db.git_sha = Some "abc123"
        && persisted.Db.git_branch = Some "feature/branch"
        && persisted.Db.git_origin_url
           = Some "git@example.com:openai/codex.git");
    pin "insert_thread_if_absent_preserves_existing_metadata" (fun () ->
        let home = temp_home "insert-absent" in
        let runtime = runtime_of home in
        let id = tid 791 in
        let existing =
          test_metadata home id home
          |> map_base (fun base ->
                 {
                   base with
                   Db.tokens_used = 123L;
                   Db.first_user_message = Some "newer preview";
                   Db.preview = Some "newer preview";
                 })
          |> set_times ~created_ms:1_700_000_000_000L
               ~updated_ms:1_700_000_100_000L
               ~recency_ms:1_700_000_000_000L
        in
        is_ok (Rt.upsert_thread runtime existing)
        &&
        let fallback =
          with_base (test_metadata home id home) (fun base ->
              {
                base with
                Db.tokens_used = 0L;
                Db.first_user_message = None;
                Db.preview = None;
              })
        in
        Rt.insert_thread_if_absent runtime fallback = Ok false
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.tokens_used = 123L
        && persisted.Db.first_user_message = Some "newer preview"
        && persisted.Db.preview = Some "newer preview"
        && persisted.Db.updated_at_ms = 1_700_000_100_000L);
    pin "update_thread_git_info_can_clear_fields" (fun () ->
        let home = temp_home "git-clear" in
        let runtime = runtime_of home in
        let id = tid 790 in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              {
                base with
                Db.git_sha = Some "abc123";
                Db.git_branch = Some "feature/branch";
                Db.git_origin_url =
                  Some "git@example.com:openai/codex.git";
              })
        in
        is_ok (Rt.upsert_thread runtime metadata)
        && Rt.update_thread_git_info runtime id ~git_sha:(Some None)
             ~git_branch:(Some None) ~git_origin_url:(Some None)
           = Ok true
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.git_sha = None
        && persisted.Db.git_branch = None
        && persisted.Db.git_origin_url = None);
    pin "touch_thread_updated_at_updates_only_updated_at" (fun () ->
        let home = temp_home "touch-updated" in
        let runtime = runtime_of home in
        let id = tid 791 in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              {
                base with
                Db.title = "original title";
                Db.first_user_message = Some "first-user-message";
                Db.preview = None;
              })
        in
        is_ok (Rt.upsert_thread runtime metadata)
        && Rt.touch_thread_updated_at runtime id 1_700_001_111_000L
           = Ok true
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.updated_at_ms = 1_700_001_111_000L
        && persisted.Db.title = "original title"
        && persisted.Db.first_user_message = Some "first-user-message"
        && persisted.Db.preview = Some "first-user-message");
    pin "token_usage_preserves_concurrent_edits_and_requires_current_spawn_metadata"
      (fun () ->
        let home = temp_home "token-usage" in
        let runtime = runtime_of home in
        let id = tid 950001 in
        let parent = tid 950002 in
        let source =
          Printf.sprintf
            "{\"subagent\":{\"thread_spawn\":{\"parent_thread_id\":\"%s\",\"depth\":1}}}"
            parent
        in
        let metadata =
          with_base (test_metadata home id home) (fun base ->
              { base with Db.tokens_used = 42L; Db.source })
        in
        is_ok (Rt.upsert_thread runtime metadata)
        && ok_bool (Rt.update_thread_title runtime id "new title")
        &&
        let expected = get_exn runtime id in
        let updated_at_ms =
          Int64.add expected.Rt.base.Db.updated_at_ms 2000L
        in
        Rt.update_thread_token_usage runtime metadata ~updated_at_ms
          ~total_tokens:(-1L)
        = Ok true
        &&
        let expected =
          with_base expected (fun base ->
              {
                base with
                Db.updated_at = Int64.div updated_at_ms 1000L;
                Db.updated_at_ms;
                Db.tokens_used = 0L;
              })
        in
        get_exn runtime id = expected
        && sql_exec (state_db home)
             ("DELETE FROM thread_spawn_edges WHERE child_thread_id = "
              ^ Db.sql_text id ^ ";")
        && Rt.update_thread_token_usage runtime metadata ~updated_at_ms
             ~total_tokens:123L
           = Ok false
        &&
        let cli_metadata =
          with_base metadata (fun base -> { base with Db.source = "cli" })
        in
        Rt.update_thread_token_usage runtime cli_metadata ~updated_at_ms
          ~total_tokens:123L
        = Ok false
        && get_exn runtime id = expected
        && Rt.list_thread_spawn_children runtime parent = Ok []);
    pin "touch_thread_recency_at_is_monotonic_and_survives_stale_upsert"
      (fun () ->
        let home = temp_home "touch-recency" in
        let runtime = runtime_of home in
        let id = tid 792 in
        let metadata = test_metadata home id home in
        let original_recency_ms = metadata.Rt.base.Db.recency_at_ms in
        is_ok (Rt.upsert_thread runtime metadata)
        && Rt.touch_thread_recency_at runtime id 1_700_001_111_123L
           = Ok true
        &&
        let stale =
          metadata
          |> map_base (fun base ->
                 { base with Db.title = "updated metadata" })
          |> set_times ~created_ms:1_700_000_000_000L
               ~updated_ms:1_700_001_222_456L
               ~recency_ms:original_recency_ms
        in
        is_ok (Rt.upsert_thread runtime stale)
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.recency_at_ms = 1_700_001_111_123L
        && persisted.Db.updated_at_ms = 1_700_001_222_456L
        && persisted.Db.title = "updated metadata"
        && Rt.touch_thread_recency_at runtime id original_recency_ms
           = Ok true
        &&
        let persisted = get_exn runtime id in
        persisted.Rt.base.Db.recency_at_ms = 1_700_001_111_124L
        &&
        let earlier =
          Rt.allocate_thread_recency_at runtime (now_ms ())
        in
        let later = Rt.allocate_thread_recency_at runtime earlier in
        ok_bool (Rt.apply_allocated_thread_recency_at runtime id later)
        && ok_bool (Rt.apply_allocated_thread_recency_at runtime id earlier)
        && ok_bool (Rt.apply_allocated_thread_recency_at runtime id earlier)
        &&
        let expected =
          with_base persisted (fun base ->
              {
                base with
                Db.recency_at = Int64.div later 1000L;
                Db.recency_at_ms = later;
              })
        in
        get_exn runtime id = expected);
    pin "list_threads_orders_and_pages_by_recency_at" (fun () ->
        let home = temp_home "list-recency" in
        let runtime = runtime_of home in
        let first = tid 793 in
        let second = tid 794 in
        let third = tid 795 in
        let recency_ms = 1_700_002_000_456L in
        List.for_all
          (fun id ->
            let metadata =
              test_metadata home id home
              |> set_times ~created_ms:1_700_000_000_000L
                   ~updated_ms:1_700_000_000_000L ~recency_ms
            in
            is_ok (Rt.upsert_thread runtime metadata))
          [ first; second; third ]
        && sql_exec (state_db home)
             (Printf.sprintf
                "UPDATE threads SET recency_at = %Ld, recency_at_ms = %Ld;"
                (Int64.div recency_ms 1000L) recency_ms)
        &&
        let page anchor_opt =
          must
            (Rt.list_threads runtime ~page_size:1
               (filters ~anchor:anchor_opt ~sort:Workers.Sort_recency_at
                  ~dir:Workers.Sort_desc ()))
        in
        let first_page = page None in
        page_ids first_page = [ third ]
        && first_page.Rt.page_next_anchor
           = Some (anchor recency_ms (Some third))
        &&
        let second_page = page first_page.Rt.page_next_anchor in
        page_ids second_page = [ second ]
        && second_page.Rt.page_next_anchor
           = Some (anchor recency_ms (Some second))
        &&
        let third_page = page second_page.Rt.page_next_anchor in
        page_ids third_page = [ first ]
        && third_page.Rt.page_next_anchor = None);
    pin "thread_updated_at_uses_unique_epoch_millis_and_reads_legacy_seconds"
      (fun () ->
        let home = temp_home "epoch-millis" in
        let runtime = runtime_of home in
        let first = tid 901 in
        let second = tid 902 in
        let older = tid 903 in
        let updated_ms = 1_700_001_111_123L in
        let seed id updated_ms recency_ms =
          let metadata =
            test_metadata home id home
            |> set_times ~created_ms:1_700_000_000_000L ~updated_ms
                 ~recency_ms
          in
          is_ok (Rt.upsert_thread runtime metadata)
        in
        seed first updated_ms updated_ms
        && seed second updated_ms updated_ms
        &&
        let first_row = (get_exn runtime first).Rt.base in
        let second_row = (get_exn runtime second).Rt.base in
        first_row.Db.updated_at_ms = updated_ms
        && second_row.Db.updated_at_ms = Int64.succ updated_ms
        && first_row.Db.recency_at_ms = updated_ms
        && second_row.Db.recency_at_ms = Int64.succ updated_ms
        && state_int home "created_at"
             ("FROM threads WHERE id = " ^ Db.sql_text second)
           = second_row.Db.created_at
        && state_int home "updated_at"
             ("FROM threads WHERE id = " ^ Db.sql_text second)
           = 1_700_001_111L
        && state_int home "created_at_ms"
             ("FROM threads WHERE id = " ^ Db.sql_text second)
           = second_row.Db.created_at_ms
        && state_int home "updated_at_ms"
             ("FROM threads WHERE id = " ^ Db.sql_text second)
           = Int64.succ updated_ms
        && seed older 1_700_001_100_123L 1_700_000_000_000L
        && (get_exn runtime older).Rt.base.Db.updated_at_ms
           = 1_700_001_100_123L
        && sql_exec (state_db home)
             (Printf.sprintf
                "UPDATE threads SET updated_at = 1700001112 WHERE id = %s;"
                (Db.sql_text first))
        && (get_exn runtime first).Rt.base.Db.updated_at_ms
           = 1_700_001_112_000L);
    pin "apply_rollout_items_uses_override_updated_at_when_provided"
      (fun () ->
        let home = temp_home "apply-override" in
        let runtime = runtime_of home in
        let id = tid 792 in
        let metadata = test_metadata home id home in
        is_ok (Rt.upsert_thread runtime metadata)
        &&
        let seed =
          builder_metadata id metadata.Rt.base.Db.rollout_path
            metadata.Rt.base.Db.created_at_ms "cli"
        in
        let usage =
          {
            Proto.token_usage_default with
            Proto.total_tokens = 321L;
          }
        in
        let item =
          R.Item_event_msg
            {
              event =
                Proto.Token_count_event
                  {
                    info =
                      Some
                        {
                          Proto.total_token_usage = usage;
                          Proto.last_token_usage =
                            Proto.token_usage_default;
                          Proto.last_usage_includes_reasoning = None;
                          Proto.model_context_window = None;
                        };
                    rate_limits = None;
                  };
              rejected_audio_file_ids = [];
            }
        in
        is_ok
          (Rt.apply_rollout_items runtime seed [ item ]
             ~new_thread_memory_mode:None
             ~updated_at_override_ms:(Some 1_700_001_234_000L))
        &&
        let persisted = (get_exn runtime id).Rt.base in
        persisted.Db.tokens_used = 321L
        && persisted.Db.updated_at_ms = 1_700_001_234_000L);
    pin "thread_spawn_edges_track_directional_status" (fun () ->
        let home = temp_home "spawn-directional" in
        let runtime = runtime_of home in
        let parent = tid 900 in
        let child = tid 901 in
        let grandchild = tid 902 in
        is_ok
          (Rt.upsert_thread_spawn_edge runtime ~parent_thread_id:parent
             ~child_thread_id:child ~status:"open")
        && is_ok
             (Rt.upsert_thread_spawn_edge runtime ~parent_thread_id:child
                ~child_thread_id:grandchild ~status:"open")
        && Rt.list_thread_spawn_children_with_status runtime parent "open"
           = Ok [ child ]
        && Rt.list_thread_spawn_descendants_with_status runtime parent
             "open"
           = Ok [ child; grandchild ]
        && is_ok (Rt.set_thread_spawn_edge_status runtime child "closed")
        && Rt.list_thread_spawn_children_with_status runtime parent "open"
           = Ok []
        && Rt.list_thread_spawn_children_with_status runtime parent
             "closed"
           = Ok [ child ]
        && Rt.list_thread_spawn_descendants_with_status runtime parent
             "closed"
           = Ok [ child ]
        && Rt.list_thread_spawn_descendants_with_status runtime child "open"
           = Ok [ grandchild ]
        && Rt.list_thread_spawn_descendants runtime parent
           = Ok [ child; grandchild ]);
    pin "thread_spawn_children_without_status_filter_lists_all_statuses"
      (fun () ->
        let home = temp_home "spawn-all" in
        let runtime = runtime_of home in
        let parent = tid 910 in
        let open_child = tid 911 in
        let closed_child = tid 912 in
        let future_child = tid 913 in
        is_ok
          (Rt.upsert_thread_spawn_edge runtime ~parent_thread_id:parent
             ~child_thread_id:open_child ~status:"open")
        && is_ok
             (Rt.upsert_thread_spawn_edge runtime ~parent_thread_id:parent
                ~child_thread_id:closed_child ~status:"closed")
        && sql_exec (state_db home)
             (Printf.sprintf
                "INSERT INTO thread_spawn_edges (parent_thread_id, \
                 child_thread_id, status) VALUES (%s, %s, 'future');"
                (Db.sql_text parent) (Db.sql_text future_child))
        && Rt.list_thread_spawn_children runtime parent
           = Ok [ open_child; closed_child; future_child ]);
  ]

(* ---- projects ---- *)

let root path = { Stores.root_path = path }

let create_project_exn runtime ~name ~roots ~metadata ~thread_ids ~key =
  must
    (Rt.create_project runtime ~name ~roots ~metadata ~thread_ids
       ~idempotency_key:key)

let list_projects_exn runtime ~cursor ~limit ~sort_key ~sort_direction =
  must (Rt.list_projects runtime ~cursor ~limit ~sort_key ~sort_direction)

let project_checks =
  [
    pin "project_lifecycle_preserves_order_and_clears_assignments"
      (fun () ->
        let home = temp_home "project-lifecycle" in
        let runtime = runtime_of home in
        let id = tid 960001 in
        let metadata =
          builder_metadata id (home ^ "/thread.jsonl") (now_ms ()) "cli"
        in
        is_ok (Rt.upsert_thread runtime metadata)
        &&
        let roots = [ root "/tmp/one"; root "/tmp/two" ] in
        let created =
          create_project_exn runtime ~name:"Work" ~roots
            ~metadata:[ ("color", "blue") ] ~thread_ids:[ id ]
            ~key:"state:project-lifecycle"
        in
        let project = created.Rt.created_project in
        project.Stores.project_position = 0L
        && project.Stores.project_roots = roots
        && (get_exn runtime id).Rt.project_id
           = Some project.Stores.project_id
        &&
        let unchanged =
          must
            (Rt.update_project runtime project.Stores.project_id ~name:None
               ~roots:None ~metadata:None)
        in
        (match unchanged with
         | Some (unchanged_project, false) ->
             unchanged_project.Stores.project_updated_at_ms
             = project.Stores.project_updated_at_ms
         | _ -> false)
        && ok_bool (Rt.touch_thread_updated_at runtime id (now_ms ()))
        && Rt.get_project runtime project.Stores.project_id
           = Ok (Some project)
        && is_ok
             (Rt.mark_archived runtime id
                ~rollout_path:(home ^ "/archived.jsonl")
                ~archived_at:(Int64.div (now_ms ()) 1000L))
        && Rt.get_project runtime project.Stores.project_id
           = Ok
               (Some
                  { project with Stores.project_recency_at_ms = None })
        && is_ok
             (Rt.mark_unarchived runtime id
                ~rollout_path:metadata.Rt.base.Db.rollout_path)
        && Rt.get_project runtime project.Stores.project_id
           = Ok (Some project)
        && is_ok
             (Rt.mark_archived runtime id
                ~rollout_path:metadata.Rt.base.Db.rollout_path
                ~archived_at:(Int64.div (now_ms ()) 1000L))
        &&
        let active_id = tid 960002 in
        let active_metadata =
          builder_metadata active_id (home ^ "/active.jsonl") (now_ms ())
            "cli"
        in
        is_ok (Rt.upsert_thread runtime active_metadata)
        && is_ok
             (Rt.set_thread_project runtime active_id
                (Some project.Stores.project_id))
        &&
        let active_recency =
          (get_exn runtime active_id).Rt.base.Db.recency_at_ms
        in
        is_ok
          (Rt.mark_unarchived runtime id
             ~rollout_path:metadata.Rt.base.Db.rollout_path)
        && Rt.get_project runtime project.Stores.project_id
           = Ok
               (Some
                  {
                    project with
                    Stores.project_recency_at_ms = Some active_recency;
                  })
        && is_ok (Rt.set_thread_project runtime active_id None)
        && Rt.get_project runtime project.Stores.project_id
           = Ok (Some project)
        && is_ok
             (Rt.set_thread_project runtime active_id
                (Some project.Stores.project_id))
        && is_ok (Rt.delete_thread runtime active_id)
        && Rt.get_project runtime project.Stores.project_id
           = Ok (Some project)
        && is_ok (Rt.upsert_thread runtime active_metadata)
        && is_ok
             (Rt.set_thread_project runtime active_id
                (Some project.Stores.project_id))
        && is_ok
             (Rt.mark_archived runtime id
                ~rollout_path:metadata.Rt.base.Db.rollout_path
                ~archived_at:(Int64.div (now_ms ()) 1000L))
        &&
        (match
           must (Rt.delete_project runtime project.Stores.project_id)
         with
         | Some (active_ids, archived_ids) ->
             active_ids = [ active_id ] && archived_ids = [ id ]
         | None -> false)
        && (get_exn runtime id).Rt.project_id = None
        && (get_exn runtime active_id).Rt.project_id = None
        && Rt.get_project runtime project.Stores.project_id = Ok None);
    pin "project_idempotency_keys_replay_and_survive_deletion" (fun () ->
        let home = temp_home "project-idempotency" in
        let runtime = runtime_of home in
        let created =
          create_project_exn runtime ~name:"Imported" ~roots:[]
            ~metadata:[] ~thread_ids:[] ~key:"desktop:legacy-project"
        in
        created.Rt.created
        && Rt.get_project_by_idempotency_key runtime
             "desktop:legacy-project"
           = Ok (Some created.Rt.created_project)
        &&
        let replayed =
          create_project_exn runtime ~name:"Changed payload" ~roots:[]
            ~metadata:[] ~thread_ids:[] ~key:"desktop:legacy-project"
        in
        not replayed.Rt.created
        && replayed.Rt.created_project = created.Rt.created_project
        && is_ok
             (Rt.delete_project runtime
                created.Rt.created_project.Stores.project_id)
        && (match
              Rt.get_project_by_idempotency_key runtime
                "desktop:legacy-project"
            with
            | Error e ->
                contains e "idempotency key refers to deleted project"
            | Ok _ -> false)
        && (match
              Rt.create_project runtime ~name:"Recreated" ~roots:[]
                ~metadata:[] ~thread_ids:[]
                ~idempotency_key:"desktop:legacy-project"
            with
            | Error e ->
                contains e "idempotency key refers to deleted project"
            | Ok _ -> false));
    pin "project_import_rejects_unknown_thread_without_partial_project"
      (fun () ->
        let home = temp_home "project-unknown-thread" in
        let runtime = runtime_of home in
        (match
           Rt.create_project runtime ~name:"Work" ~roots:[] ~metadata:[]
             ~thread_ids:[ tid 123 ] ~idempotency_key:"state:unknown-thread"
         with
         | Error e -> contains e "thread not found"
         | Ok _ -> false)
        && (list_projects_exn runtime ~cursor:None ~limit:10
              ~sort_key:Stores.Project_position
              ~sort_direction:Stores.Sort_asc)
             .Rt.projects
           = []);
    pin "project_updates_preserve_omitted_fields_across_concurrent_writers"
      (fun () ->
        let home = temp_home "project-concurrent" in
        let runtime_one = runtime_of home in
        let runtime_two = runtime_of home in
        let created =
          create_project_exn runtime_one ~name:"Work" ~roots:[]
            ~metadata:[] ~thread_ids:[] ~key:"state:concurrent-update"
        in
        let id = created.Rt.created_project.Stores.project_id in
        is_ok
          (Rt.update_project runtime_one id ~name:(Some "Renamed")
             ~roots:None ~metadata:None)
        && is_ok
             (Rt.update_project runtime_two id ~name:None ~roots:None
                ~metadata:(Some [ ("color", "blue") ]))
        &&
        match must (Rt.get_project runtime_one id) with
        | Some updated ->
            updated.Stores.project_name = "Renamed"
            && updated.Stores.project_metadata = [ ("color", "blue") ]
        | None -> false);
    pin "project_list_rejects_malformed_cursors" (fun () ->
        let home = temp_home "project-cursors" in
        let runtime = runtime_of home in
        List.for_all
          (fun cursor ->
            match
              Rt.list_projects runtime ~cursor:(Some cursor) ~limit:10
                ~sort_key:Stores.Project_position
                ~sort_direction:Stores.Sort_asc
            with
            | Error e ->
                String.length e >= 23
                && String.sub e 0 23 = "invalid project cursor:"
            | Ok _ -> false)
          [
            "";
            "123";
            "+123|00000000-0000-0000-0000-000000000000";
            "000123|00000000-0000-0000-0000-000000000000";
            "-0|00000000-0000-0000-0000-000000000000";
            "-1|00000000-0000-0000-0000-000000000000";
            "123|not-a-uuid";
            "123|00000000000000000000000000000000";
            "123|00000000-0000-0000-0000-00000000000A";
            "123|00000000-0000-0000-0000-000000000000|extra";
            "not-a-position|00000000-0000-0000-0000-000000000000";
          ]);
    pin "project_list_cursor_round_trips_across_pages" (fun () ->
        let home = temp_home "project-cursor-pages" in
        let runtime = runtime_of home in
        List.for_all
          (fun name ->
            is_ok
              (Rt.create_project runtime ~name ~roots:[] ~metadata:[]
                 ~thread_ids:[] ~idempotency_key:name))
          [ "One"; "Two" ]
        &&
        let first =
          list_projects_exn runtime ~cursor:None ~limit:1
            ~sort_key:Stores.Project_position
            ~sort_direction:Stores.Sort_asc
        in
        List.length first.Rt.projects = 1
        &&
        match first.Rt.next_cursor with
        | None -> false
        | Some cursor ->
            let second =
              list_projects_exn runtime ~cursor:(Some cursor) ~limit:1
                ~sort_key:Stores.Project_position
                ~sort_direction:Stores.Sort_asc
            in
            List.length second.Rt.projects = 1
            && (List.hd first.Rt.projects).Stores.project_id
               <> (List.hd second.Rt.projects).Stores.project_id
            && second.Rt.next_cursor = None);
    pin "project_list_orders_and_pages_recency_with_roots_and_nulls"
      (fun () ->
        let home = temp_home "project-recency" in
        let runtime = runtime_of home in
        let counter = ref 970000 in
        let seed (name, recency_opt, archived) =
          let thread_ids =
            match recency_opt with
            | None -> []
            | Some timestamp ->
                List.map
                  (fun timestamp ->
                    incr counter;
                    let id = tid !counter in
                    let metadata =
                      builder_metadata id (home ^ "/" ^ id ^ ".jsonl")
                        timestamp "exec"
                    in
                    let metadata =
                      if archived then
                        with_base metadata (fun base ->
                            {
                              base with
                              Db.archived = true;
                              Db.archived_at =
                                Some (Int64.div (now_ms ()) 1000L);
                            })
                      else metadata
                    in
                    if not (is_ok (Rt.upsert_thread runtime metadata)) then
                      failwith "seed upsert";
                    if
                      not
                        (sql_exec (state_db home)
                           (Printf.sprintf
                              "UPDATE threads SET recency_at_ms = %Ld, \
                               recency_at = %Ld WHERE id = %s;"
                              timestamp
                              (Int64.div timestamp 1000L)
                              (Db.sql_text id)))
                    then failwith "seed recency";
                    id)
                  [ Int64.pred timestamp; timestamp ]
          in
          let created =
            create_project_exn runtime ~name
              ~roots:[ root "/tmp/z"; root "/tmp/a" ]
              ~metadata:[] ~thread_ids ~key:name
          in
          let expected =
            {
              created.Rt.created_project with
              Stores.project_recency_at_ms =
                (if archived then None else recency_opt);
            }
          in
          if created.Rt.created_project <> expected then
            failwith "created recency";
          if
            Rt.get_project runtime expected.Stores.project_id
            <> Ok (Some expected)
          then failwith "get recency";
          expected
        in
        let projects =
          List.map seed
            [
              ("older", Some 1_700_000_000_001L, false);
              ("tie-a", Some 1_700_000_000_002L, false);
              ("tie-b", Some 1_700_000_000_002L, false);
              ("empty", None, false);
              ("archived", Some 1_700_000_010_000L, true);
            ]
        in
        let by_id =
          List.sort (fun a b ->
              String.compare a.Stores.project_id b.Stores.project_id)
        in
        let ties = by_id [ List.nth projects 1; List.nth projects 2 ] in
        let empty = by_id [ List.nth projects 3; List.nth projects 4 ] in
        let ascending = [ List.hd projects ] @ ties @ empty in
        let descending = List.rev ties @ [ List.hd projects ] @ List.rev empty in
        List.for_all
          (fun (sort_key, sort_direction, expected) ->
            List.for_all
              (fun limit ->
                let rec collect cursor acc =
                  let page =
                    list_projects_exn runtime ~cursor ~limit ~sort_key
                      ~sort_direction
                  in
                  let acc = acc @ page.Rt.projects in
                  if List.length acc > List.length expected then acc
                  else
                    match page.Rt.next_cursor with
                    | None -> acc
                    | Some _ as next -> collect next acc
                in
                collect None [] = expected)
              [ 1; 2; 3; 10 ])
          [
            (Stores.Project_position, Stores.Sort_asc, projects);
            ( Stores.Project_position,
              Stores.Sort_desc,
              List.rev projects );
            (Stores.Project_recency_at, Stores.Sort_asc, ascending);
            (Stores.Project_recency_at, Stores.Sort_desc, descending);
          ]
        &&
        let first =
          list_projects_exn runtime ~cursor:None ~limit:1
            ~sort_key:Stores.Project_recency_at
            ~sort_direction:Stores.Sort_desc
        in
        is_ok
          (Rt.delete_project runtime
             (List.hd first.Rt.projects).Stores.project_id)
        &&
        let rest =
          list_projects_exn runtime ~cursor:first.Rt.next_cursor ~limit:10
            ~sort_key:Stores.Project_recency_at
            ~sort_direction:Stores.Sort_desc
        in
        rest.Rt.projects = List.tl descending
        && rest.Rt.next_cursor = None
        &&
        let details =
          must
            (Rt.explain_project_list runtime ~cursor:None ~limit:50
               ~sort_key:Stores.Project_recency_at
               ~sort_direction:Stores.Sort_desc)
        in
        List.exists
          (fun detail ->
            contains detail
              "USING COVERING INDEX idx_threads_project_recency")
          details);
    pin "project_list_rejects_cursor_sort_mismatches" (fun () ->
        let home = temp_home "project-cursor-mismatch" in
        let runtime = runtime_of home in
        List.for_all
          (fun cursor ->
            not
              (is_ok
                 (Rt.list_projects runtime ~cursor:(Some cursor) ~limit:10
                    ~sort_key:Stores.Project_recency_at
                    ~sort_direction:Stores.Sort_desc)))
          [
            "1|00000000-0000-0000-0000-000000000000";
            "v1|position|desc|1|00000000-0000-0000-0000-000000000000";
            "v1|recencyAt|asc|1|00000000-0000-0000-0000-000000000000";
            "v2|recencyAt|desc|1|00000000-0000-0000-0000-000000000000";
            "v1|recencyAt|desc|01|00000000-0000-0000-0000-000000000000";
            "v1|recencyAt|desc|null|not-a-uuid";
          ]);
    pin "project_move_reorders_projects_and_preserves_no_op_timestamp"
      (fun () ->
        let home = temp_home "project-move" in
        let runtime = runtime_of home in
        let create name key =
          (create_project_exn runtime ~name ~roots:[] ~metadata:[]
             ~thread_ids:[] ~key)
            .Rt.created_project
        in
        let one = create "One" "state:move-one" in
        let two = create "Two" "state:move-two" in
        let three = create "Three" "state:move-three" in
        Rt.move_project runtime three.Stores.project_id
          (Some one.Stores.project_id)
        = Ok (Some true)
        &&
        let reordered =
          list_projects_exn runtime ~cursor:None ~limit:10
            ~sort_key:Stores.Project_position
            ~sort_direction:Stores.Sort_asc
        in
        List.map (fun p -> p.Stores.project_id) reordered.Rt.projects
        = [
            three.Stores.project_id;
            one.Stores.project_id;
            two.Stores.project_id;
          ]
        && List.map (fun p -> p.Stores.project_position) reordered.Rt.projects
           = [ 0L; 1L; 2L ]
        &&
        let moved =
          match must (Rt.get_project runtime three.Stores.project_id) with
          | Some project -> project
          | None -> failwith "moved project missing"
        in
        Rt.move_project runtime three.Stores.project_id
          (Some one.Stores.project_id)
        = Ok (Some false)
        && (match must (Rt.get_project runtime three.Stores.project_id) with
            | Some project ->
                project.Stores.project_updated_at_ms
                = moved.Stores.project_updated_at_ms
            | None -> false)
        && Rt.move_project runtime three.Stores.project_id
             (Some three.Stores.project_id)
           = Error
               (Printf.sprintf "project %s cannot be moved before itself"
                  three.Stores.project_id)
        && Rt.move_project runtime three.Stores.project_id
             (Some "00000000-0000-0000-0000-000000000000")
           = Error
               "before project not found: \
                00000000-0000-0000-0000-000000000000"
        && Rt.move_project runtime "00000000-0000-0000-0000-000000000000"
             None
           = Ok None);
    pin "initial_project_assignment_is_inserted_with_thread_row" (fun () ->
        let home = temp_home "project-initial" in
        let runtime = runtime_of home in
        let created =
          create_project_exn runtime ~name:"Work" ~roots:[] ~metadata:[]
            ~thread_ids:[] ~key:"state:initial-assignment"
        in
        let project = created.Rt.created_project in
        let id = tid 980001 in
        let metadata =
          {
            (builder_metadata id (home ^ "/thread.jsonl") (now_ms ()) "cli")
            with
            Rt.project_id = Some project.Stores.project_id;
          }
        in
        Rt.insert_thread_if_absent runtime metadata = Ok true
        && (get_exn runtime id).Rt.project_id
           = Some project.Stores.project_id
        &&
        let missing_id = tid 980002 in
        let missing_metadata =
          {
            (builder_metadata missing_id (home ^ "/missing-project.jsonl")
               (now_ms ()) "cli")
            with
            Rt.project_id = Some "00000000-0000-0000-0000-000000000000";
          }
        in
        (match Rt.insert_thread_if_absent runtime missing_metadata with
         | Error e -> contains e "FOREIGN KEY constraint failed"
         | Ok _ -> false)
        && Rt.get_thread runtime missing_id = Ok None
        && Rt.delete_project runtime project.Stores.project_id
           = Ok (Some ([ id ], [])));
  ]

let checks =
  thread_checks_a @ thread_checks_b @ thread_checks_c @ project_checks

let check_count = List.length checks
