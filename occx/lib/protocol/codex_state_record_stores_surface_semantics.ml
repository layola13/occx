(* Shallow-pin deepening round 25 (2026-12-25), protocol line:
   executable semantic 1:1 pins for 42 Registered_semantics
   cases completing runtime/thread_attachments_tests.rs (9),
   runtime/thread_section_order_tests.rs (5),
   runtime/thread_sections_tests.rs (2),
   runtime/thread_read_state_tests.rs (2),
   runtime/external_agent_config_imports_tests.rs (2),
   runtime/guardian_feedback_tests.rs (2),
   runtime/model_ids_tests.rs (2),
   runtime/thread_metadata_tests.rs (1), runtime/remote_
   control.rs tests (3), runtime/backfill.rs tests (4),
   runtime/recovery_tests.rs (5) and telemetry.rs tests (1).
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against
   Codex_state_record_stores_runtime over the real state/logs/
   goals/memories/queue SQLite databases. Modelled deltas, as
   in prior rounds: async surfaces are their synchronous
   bodies -- concurrent upstream calls run sequentially in the
   order listed, each statement still atomic in SQLite and
   Immediate plans still one transaction script; generated
   UUIDs are fixed stable ids except where upstream mints
   (attachment/section/guardian ids, read-state revisions,
   model-id seeds), which stay minted; direct SQL in pins
   mirrors the upstream tests' own sqlx setup/assertion
   queries; the backfill writer-slot holder is a sqlite3 CLI
   child holding BEGIN IMMEDIATE. ococ overlap registered
   only: ococ has no codex state record-store surface; nothing
   reused. *)

module Db = Codex_state_db
module Stores = Codex_state_runtime_record_stores
module Rt = Codex_state_threads_projects_runtime
module Rs = Codex_state_record_stores_runtime
module J = Codex_json
module R = Codex_rollout
module M = Codex_state_migrations
module Telemetry = Codex_state_sqlite_telemetry

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto25-rs-%s-%d-%d" label (Unix.getpid ())
         !counter)
  in
  R.mkdir_p dir;
  dir

let tid n = Printf.sprintf "00000000-0000-0000-0000-%012d" n
let pin name f = (name, try f () with _ -> false)
let must = function Ok value -> value | Error e -> failwith e
let is_ok = function Ok _ -> true | Error _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let error_contains result needle =
  match result with Error e -> contains e needle | Ok _ -> false

let runtime_of home =
  match Rs.init_runtime ~codex_home:home ~provider:"test-provider" with
  | Ok runtime -> runtime
  | Error e -> failwith (Rs.runtime_db_init_error_to_string e)

(* test_support::test_thread_metadata *)
let test_metadata home id =
  let now_ms = 1_700_000_000_000L in
  Rt.metadata_of_base
    { Db.id;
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
      Db.cwd = home;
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
      Db.git_origin_url = None }

let runtime_with_threads label count =
  let home = temp_home label in
  let runtime = runtime_of home in
  let ids = List.init count (fun i -> tid (i + 1)) in
  List.iter
    (fun id -> must (Rt.upsert_thread runtime (test_metadata home id)))
    ids;
  (runtime, home, ids)

let state_db home = Db.db_path ~codex_home:home Db.Db_state
let sql_exec home sql = is_ok (Db.exec_sql (state_db home) sql)

let sql_int home expr rest =
  match Db.query (state_db home) [ expr ] rest with
  | Ok ([ cell ] :: _) -> Db.cell_int64 cell
  | _ -> -1L

let json_object fields = J.Object fields
let attachment_list runtime id =
  (must (Rs.list_thread_attachments runtime id None 10)).Rs.page_attachments

let created = function
  | Stores.Attachment_created attachment -> attachment
  | Stores.Attachment_existing _ -> failwith "expected created attachment"

let get_thread runtime id =
  match must (Rt.get_thread runtime id) with
  | Some metadata -> metadata
  | None -> failwith "thread should exist"

let section_id_of metadata =
  Option.map (fun s -> s.Rt.section_id) metadata.Rt.section

let checks =
  [
    pin "copying_attachments_is_atomic_and_independent" (fun () ->
        let runtime, home, ids = runtime_with_threads "copy" 2 in
        let source = List.nth ids 0 and destination = List.nth ids 1 in
        List.iter
          (fun key ->
            ignore
              (must
                 (Rs.add_thread_attachment runtime source "document" key
                    (json_object [ ("path", J.String key) ]))))
          [ "first"; "second" ];
        sql_exec home
          "CREATE TRIGGER fail_attachment_copy BEFORE INSERT ON \
           thread_attachments WHEN NEW.identity_key = 'second' BEGIN \
           SELECT RAISE(FAIL, 'copy failure'); END"
        && error_contains
             (Rs.copy_thread_attachments runtime source destination)
             "copy failure"
        && attachment_list runtime destination = []
        && sql_exec home "DROP TRIGGER fail_attachment_copy"
        && is_ok (Rs.copy_thread_attachments runtime source destination)
        &&
        let originals = attachment_list runtime source in
        let copied = attachment_list runtime destination in
        List.length copied = List.length originals
        && List.for_all2
             (fun original copy ->
               copy.Stores.attachment_id <> original.Stores.attachment_id
               && { copy with
                    Stores.attachment_id = original.Stores.attachment_id;
                    Stores.attachment_thread_id =
                      original.Stores.attachment_thread_id;
                    Stores.attachment_created_at =
                      original.Stores.attachment_created_at }
                  = original)
             originals copied
        && is_ok
             (Rs.remove_thread_attachment runtime source "document" "first"
              |> Result.map ignore)
        && Rt.delete_thread runtime source = Ok 1
        && attachment_list runtime destination = copied);
    pin "attachment_attachments_are_idempotent_and_scoped_to_their_thread"
      (fun () ->
        let runtime, _home, ids = runtime_with_threads "idem" 2 in
        let first =
          created
            (must
               (Rs.add_thread_attachment runtime (List.nth ids 0)
                  "pull_request" "openai/codex#123"
                  (json_object
                     [ ("url", J.String "https://github.com/openai/codex/pull/123") ])))
        in
        first.Stores.attachment_thread_id = List.nth ids 0
        && must
             (Rs.add_thread_attachment runtime (List.nth ids 0)
                "pull_request" "openai/codex#123"
                (json_object
                   [ ("url", J.String "https://github.com/openai/codex/pull/456") ]))
           = Stores.Attachment_existing first
        &&
        let other =
          created
            (must
               (Rs.add_thread_attachment runtime (List.nth ids 1)
                  "pull_request" "openai/codex#123"
                  (json_object
                     [ ("url", J.String "https://github.com/openai/codex/pull/123") ])))
        in
        first.Stores.attachment_id <> other.Stores.attachment_id
        && attachment_list runtime (List.nth ids 0) = [ first ]);
    pin "attachment_removals_return_not_found_or_the_removed_record"
      (fun () ->
        let runtime, _home, ids = runtime_with_threads "remove" 1 in
        let id = List.nth ids 0 in
        must
          (Rs.remove_thread_attachment runtime id "pull_request"
             "openai/codex#123")
        = Stores.Attachment_not_found
        &&
        let explicit =
          created
            (must
               (Rs.add_thread_attachment runtime id "pull_request"
                  "openai/codex#123"
                  (json_object
                     [ ("url", J.String "https://github.com/openai/codex/pull/123") ])))
        in
        must
          (Rs.remove_thread_attachment runtime id "pull_request"
             "openai/codex#123")
        = Stores.Attachment_removed explicit
        && attachment_list runtime id = []);
    pin "attachment_listing_scopes_pagination_to_one_thread" (fun () ->
        let runtime, _home, ids = runtime_with_threads "page" 2 in
        let expected = ref [] in
        List.iter
          (fun (thread_id, key) ->
            let outcome =
              must
                (Rs.add_thread_attachment runtime thread_id "pull_request"
                   key (json_object [ ("identity", J.String key) ]))
            in
            if thread_id = List.nth ids 0 then
              expected := !expected @ [ created outcome ])
          [ (List.nth ids 0, "first");
            (List.nth ids 0, "second");
            (List.nth ids 0, "third");
            (List.nth ids 1, "excluded") ];
        let first_page =
          must (Rs.list_thread_attachments runtime (List.nth ids 0) None 2)
        in
        first_page.Rs.page_attachments
        = [ List.nth !expected 0; List.nth !expected 1 ]
        && error_contains
             (Rs.list_thread_attachments runtime (List.nth ids 1)
                first_page.Rs.page_next_cursor 2)
             "invalid pagination cursor"
        &&
        let second_page =
          must
            (Rs.list_thread_attachments runtime (List.nth ids 0)
               first_page.Rs.page_next_cursor 2)
        in
        second_page.Rs.page_attachments = [ List.nth !expected 2 ]
        && second_page.Rs.page_next_cursor = None);
    pin "active_attachment_limit_is_freed_by_removal" (fun () ->
        let runtime, _home, ids = runtime_with_threads "limit" 1 in
        let id = List.nth ids 0 in
        for index = 0 to Stores.max_thread_attachments_per_thread - 1 do
          ignore
            (must
               (Rs.add_thread_attachment runtime id "pull_request"
                  (Printf.sprintf "attachment-%d" index)
                  (json_object [ ("index", J.Number (string_of_int index)) ])))
        done;
        (match
           must
             (Rs.add_thread_attachment runtime id "pull_request"
                "attachment-0"
                (json_object [ ("index", J.String "different") ]))
         with
         | Stores.Attachment_existing _ -> true
         | Stores.Attachment_created _ -> false)
        && error_contains
             (Rs.add_thread_attachment runtime id "pull_request"
                "one-too-many" (json_object []))
             "invalid thread attachment request: thread attachment \
              identity count exceeds"
        && (match
              must
                (Rs.remove_thread_attachment runtime id "pull_request"
                   "attachment-0")
            with
            | Stores.Attachment_removed _ -> true
            | Stores.Attachment_not_found -> false)
        && must
             (Rs.remove_thread_attachment runtime id "pull_request"
                "attachment-0")
           = Stores.Attachment_not_found
        && (match
              must
                (Rs.add_thread_attachment runtime id "pull_request"
                   "one-too-many" (json_object []))
            with
            | Stores.Attachment_created _ -> true
            | Stores.Attachment_existing _ -> false));
    pin "attachments_survive_restart_and_archive_but_cascade_on_thread_deletion"
      (fun () ->
        let runtime, home, ids = runtime_with_threads "restart" 1 in
        let id = List.nth ids 0 in
        let attachment =
          created
            (must
               (Rs.add_thread_attachment runtime id "pull_request"
                  "openai/codex#123"
                  (json_object
                     [ ("url", J.String "https://github.com/openai/codex/pull/123") ])))
        in
        let reopened = runtime_of home in
        attachment_list reopened id = [ attachment ]
        && is_ok
             (Rt.mark_archived reopened id
                ~rollout_path:(home ^ "/archived.jsonl")
                ~archived_at:(Db.now_secs ()))
        && is_ok
             (Rt.mark_unarchived reopened id
                ~rollout_path:(home ^ "/archived.jsonl"))
        && attachment_list reopened id = [ attachment ]
        && Rt.delete_thread reopened id = Ok 1
        && attachment_list reopened id = []);
    pin "attachment_requests_reject_invalid_identity_payload_and_cursor"
      (fun () ->
        let runtime, _home, ids = runtime_with_threads "invalid" 1 in
        let id = List.nth ids 0 in
        List.for_all
          (fun (attachment_type, key, expected) ->
            error_contains
              (Rs.add_thread_attachment runtime id attachment_type key
                 (json_object []))
              expected)
          [ (" ", "pr", "type must not be empty");
            ( String.make (Stores.max_thread_attachment_type_bytes + 1) 'x',
              "pr", "type exceeds" );
            ("pull_request", " ", "key must not be empty");
            ( "pull_request",
              String.make (Stores.max_thread_attachment_identity_key_bytes + 1)
                'x',
              "key exceeds" ) ]
        && error_contains
             (Rs.add_thread_attachment runtime id "pull_request" "pr"
                (J.String
                   (String.make Stores.max_thread_attachment_payload_bytes
                      'x')))
             "payload exceeds"
        && error_contains
             (Rs.list_thread_attachments runtime id (Some "not-a-cursor") 10)
             "invalid pagination cursor"
        && error_contains
             (Rs.add_thread_attachment runtime (tid 999) "pull_request" "pr"
                (json_object []))
             "thread not found");
    pin "concurrent_attachment_attachments_preserve_one_deterministic_identity"
      (fun () ->
        let runtime, _home, ids = runtime_with_threads "conc-attach" 1 in
        let id = List.nth ids 0 in
        let created_count = ref 0 in
        for _ = 1 to 8 do
          match
            must
              (Rs.add_thread_attachment runtime id "pull_request"
                 "openai/codex#123"
                 (json_object
                    [ ("url", J.String "https://github.com/openai/codex/pull/123") ]))
          with
          | Stores.Attachment_created _ -> incr created_count
          | Stores.Attachment_existing _ -> ()
        done;
        !created_count = 1
        && List.length (attachment_list runtime id) = 1);
    pin "attachment_reverse_lookup_filters_pages_and_tracks_membership"
      (fun () ->
        let runtime, home, ids = runtime_with_threads "reverse" 3 in
        sql_exec home "UPDATE threads SET preview = '', first_user_message = ''"
        && List.for_all
             (fun id ->
               is_ok
                 (Rs.add_thread_attachment runtime id "worktree"
                    "repo|branch" (json_object [])
                  |> Result.map ignore))
             [ List.nth ids 0; List.nth ids 1 ]
        && is_ok
             (Rs.add_thread_attachment runtime (List.nth ids 2)
                "pull_request" "repo|branch" (json_object [])
              |> Result.map ignore)
        && is_ok
             (Rs.add_thread_attachment runtime (List.nth ids 2) "worktree"
                "other" (json_object [])
              |> Result.map ignore)
        && is_ok
             (Rt.mark_archived runtime (List.nth ids 0)
                ~rollout_path:(home ^ "/archived.jsonl")
                ~archived_at:(Db.now_secs ()))
        &&
        let archived_thread =
          { Rs.owner_thread_id = List.nth ids 0; Rs.owner_archived = true }
        in
        let active_thread =
          { Rs.owner_thread_id = List.nth ids 1; Rs.owner_archived = false }
        in
        let first_page =
          must
            (Rs.list_thread_attachment_threads runtime "worktree"
               "repo|branch" Stores.Attachment_all None 1)
        in
        first_page.Rs.owner_threads = [ archived_thread ]
        &&
        let cursor =
          match first_page.Rs.owner_next_cursor with
          | Some cursor -> cursor
          | None -> failwith "second owner requires continuation"
        in
        must
          (Rs.list_thread_attachment_threads runtime "worktree" "repo|branch"
             Stores.Attachment_all (Some cursor) 1)
        = { Rs.owner_threads = [ active_thread ];
            Rs.owner_next_cursor = None }
        && List.for_all
             (fun (attachment_type, key, filter) ->
               error_contains
                 (Rs.list_thread_attachment_threads runtime attachment_type
                    key filter (Some cursor) 1)
                 "invalid pagination cursor")
             [ ("pull_request", "repo|branch", Stores.Attachment_all);
               ("worktree", "other", Stores.Attachment_all);
               ("worktree", "repo|branch", Stores.Attachment_non_archived) ]
        && List.for_all
             (fun (filter, expected) ->
               must
                 (Rs.list_thread_attachment_threads runtime "worktree"
                    "repo|branch" filter None 1)
               = { Rs.owner_threads = [ expected ];
                   Rs.owner_next_cursor = None })
             [ (Stores.Attachment_archived, archived_thread);
               (Stores.Attachment_non_archived, active_thread) ]
        && is_ok
             (Rs.remove_thread_attachment runtime (List.nth ids 0)
                "worktree" "repo|branch"
              |> Result.map ignore)
        && is_ok (Rt.delete_thread runtime (List.nth ids 1))
        && must
             (Rs.list_thread_attachment_threads runtime "worktree"
                "repo|branch" Stores.Attachment_all None 10)
           = { Rs.owner_threads = []; Rs.owner_next_cursor = None });
    pin "thread_section_ordering_batches_persisted_positions_and_entry_times"
      (fun () ->
        let runtime, _home, ids = runtime_with_threads "ordering" 3 in
        let first = List.nth ids 0 and second = List.nth ids 1 in
        let unsectioned = List.nth ids 2 in
        must
          (Rs.move_thread_to_section runtime first
             (Some Stores.pinned_thread_section_id) None)
        && must
             (Rs.move_thread_to_section runtime second
                (Some Stores.pinned_thread_section_id) None)
        &&
        let first_entered =
          (get_thread runtime first).Rt.section_entered_at_ms
        in
        let second_entered =
          (get_thread runtime second).Rt.section_entered_at_ms
        in
        let ordering =
          must
            (Rs.get_thread_section_ordering runtime
               [ first; second; unsectioned; tid 999; first ])
        in
        List.length ordering = 3
        && List.assoc_opt first ordering
           = Some (Some 1_000_000L, first_entered)
        && List.assoc_opt second ordering
           = Some (Some 2_000_000L, second_entered)
        && List.assoc_opt unsectioned ordering = Some (None, None)
        && must (Rs.get_thread_section_ordering runtime []) = []);
    pin "thread_sections_paginate_and_require_registered_identities"
      (fun () ->
        let home = temp_home "sections-page" in
        let runtime = runtime_of home in
        let before_pinned =
          { Stores.section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf317";
            Stores.section_name = "Before pinned";
            Stores.section_appearance = None }
        in
        let pinned =
          { Stores.section_id = Stores.pinned_thread_section_id;
            Stores.section_name = Stores.pinned_thread_section_name;
            Stores.section_appearance = None }
        in
        let after_pinned =
          { Stores.section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf319";
            Stores.section_name = "After pinned";
            Stores.section_appearance = None }
        in
        List.iter
          (fun section ->
            ignore
              (sql_exec home
                 (Printf.sprintf
                    "INSERT INTO thread_sections (id, name) VALUES (%s, %s)"
                    (Db.sql_text section.Stores.section_id)
                    (Db.sql_text section.Stores.section_name))))
          [ before_pinned; after_pinned ];
        must (Rs.get_thread_section runtime pinned.Stores.section_id)
        = Some pinned
        && must
             (Rs.get_thread_section runtime
                "01984de2-8f74-7c91-a3b2-5c5e937cf320")
           = None
        && must (Rs.list_thread_sections runtime None 1)
           = { Rs.sections_page_sections = [ before_pinned ];
               Rs.sections_page_next_cursor =
                 Some before_pinned.Stores.section_id }
        && must
             (Rs.list_thread_sections runtime
                (Some before_pinned.Stores.section_id) 1)
           = { Rs.sections_page_sections = [ pinned ];
               Rs.sections_page_next_cursor =
                 Some pinned.Stores.section_id }
        && must
             (Rs.list_thread_sections runtime
                (Some pinned.Stores.section_id) 1)
           = { Rs.sections_page_sections = [ after_pinned ];
               Rs.sections_page_next_cursor = None }
        &&
        let id = tid 1 in
        let metadata =
          { (test_metadata home id) with
            Rt.section =
              Some
                { Rt.section_id = before_pinned.Stores.section_id;
                  Rt.section_name = Some before_pinned.Stores.section_name;
                  Rt.section_appearance = None } }
        in
        is_ok (Rt.upsert_thread runtime metadata)
        && section_id_of (get_thread runtime id)
           = Some before_pinned.Stores.section_id
        && not
             (is_ok
                (Rs.move_thread_to_section runtime id
                   (Some "01984de2-8f74-7c91-a3b2-5c5e937cf320") None))
        && section_id_of (get_thread runtime id)
           = Some before_pinned.Stores.section_id);
    pin "thread_section_moves_round_trip_and_survive_rollout_reconciliation"
      (fun () ->
        let runtime, home, ids = runtime_with_threads "moves" 1 in
        let id = List.nth ids 0 in
        let metadata = test_metadata home id in
        (get_thread runtime id).Rt.section = None
        && must
             (Rs.move_thread_to_section runtime id
                (Some Stores.pinned_thread_section_id) None)
        &&
        let pinned = get_thread runtime id in
        section_id_of pinned = Some Stores.pinned_thread_section_id
        && (match pinned.Rt.section with
            | Some section ->
                section.Rt.section_name
                = Some Stores.pinned_thread_section_name
                && section.Rt.section_appearance = None
            | None -> false)
        && pinned.Rt.section_position = Some 1_000_000L
        && pinned.Rt.section_entered_at_ms <> None
        && must
             (Rs.move_thread_to_section runtime id
                (Some Stores.pinned_thread_section_id) None)
        && get_thread runtime id = pinned
        && is_ok (Rt.upsert_thread runtime metadata)
        &&
        let reconciled = get_thread runtime id in
        (reconciled.Rt.section, reconciled.Rt.section_position,
         reconciled.Rt.section_entered_at_ms)
        = (pinned.Rt.section, pinned.Rt.section_position,
           pinned.Rt.section_entered_at_ms)
        && must (Rs.move_thread_to_section runtime id None None)
        &&
        let unpinned = get_thread runtime id in
        (unpinned.Rt.section, unpinned.Rt.section_position,
         unpinned.Rt.section_entered_at_ms)
        = (None, None, None)
        && not
             (must
                (Rs.move_thread_to_section runtime (tid 999)
                   (Some Stores.pinned_thread_section_id) None)));
    pin "concurrent_section_moves_preserve_unique_positions" (fun () ->
        let runtime, home, _ids = runtime_with_threads "conc-moves" 0 in
        let ids = [ tid 71; tid 72; tid 73; tid 74; tid 75 ] in
        List.iter
          (fun id ->
            must (Rt.upsert_thread runtime (test_metadata home id)))
          ids;
        let first = List.nth ids 0 and second = List.nth ids 1 in
        let third = List.nth ids 2 and fourth = List.nth ids 3 in
        let fifth = List.nth ids 4 in
        List.for_all
          (fun id ->
            must
              (Rs.move_thread_to_section runtime id
                 (Some Stores.pinned_thread_section_id) None))
          [ first; second; third; fourth ]
        &&
        let entered_at =
          List.map
            (fun id ->
              ( id,
                match (get_thread runtime id).Rt.section_entered_at_ms with
                | Some entered -> entered
                | None -> failwith "section entry time should be recorded" ))
            [ first; second; third; fourth ]
        in
        let positions =
          match
            Db.query (state_db home) [ "section_position" ]
              (Printf.sprintf
                 "FROM threads WHERE thread_section_id = %s ORDER BY \
                  section_position, id"
                 (Db.sql_text Stores.pinned_thread_section_id))
          with
          | Ok rows ->
              List.map
                (function [ cell ] -> Db.cell_int64 cell | _ -> -1L)
                rows
          | Error _ -> []
        in
        positions = [ 1_000_000L; 2_000_000L; 3_000_000L; 4_000_000L ]
        && must
             (Rs.move_thread_to_section runtime fourth
                (Some Stores.pinned_thread_section_id) (Some first))
        && must
             (Rs.move_thread_to_section runtime third
                (Some Stores.pinned_thread_section_id) (Some first))
        && must
             (Rs.move_thread_to_section runtime fifth
                (Some Stores.pinned_thread_section_id) None)
        && must
             (Rs.move_thread_to_section runtime first
                (Some Stores.pinned_thread_section_id) (Some second))
        &&
        let ordered =
          match
            Db.query (state_db home) [ "id"; "section_position" ]
              (Printf.sprintf
                 "FROM threads WHERE thread_section_id = %s ORDER BY \
                  section_position, id"
                 (Db.sql_text Stores.pinned_thread_section_id))
          with
          | Ok rows ->
              List.map
                (function
                  | [ id; position ] -> (Db.cell_string id, Db.cell_int64 position)
                  | _ -> ("", -1L))
                rows
          | Error _ -> []
        in
        List.length ordered = 5
        && (let rec increasing = function
              | (_, a) :: ((_, b) :: _ as rest) -> a < b && increasing rest
              | _ -> true
            in
            increasing ordered)
        && (match List.rev ordered with
            | (last, _) :: _ -> last = fifth
            | [] -> false)
        && List.for_all
             (fun (id, original) ->
               (get_thread runtime id).Rt.section_entered_at_ms
               = Some original)
             entered_at);
    pin "section_moves_preserve_entry_order_and_renumber_exhausted_ranks"
      (fun () ->
        let runtime, home, _ids = runtime_with_threads "renumber" 0 in
        let custom = "01984de2-8f74-7c91-a3b2-5c5e937cf317" in
        let other = "01984de2-8f74-7c91-a3b2-5c5e937cf319" in
        List.iter
          (fun (section_id, name) ->
            ignore
              (sql_exec home
                 (Printf.sprintf
                    "INSERT INTO thread_sections (id, name) VALUES (%s, %s)"
                    (Db.sql_text section_id) (Db.sql_text name))))
          [ (custom, "Custom section"); (other, "Other section") ];
        let first = tid 51 and second = tid 52 and third = tid 53 in
        List.for_all
          (fun id ->
            is_ok (Rt.upsert_thread runtime (test_metadata home id))
            && must (Rs.move_thread_to_section runtime id (Some custom) None))
          [ first; second; third ]
        &&
        let initial = List.map (get_thread runtime) [ first; second; third ] in
        List.map (fun m -> m.Rt.section_position) initial
        = [ Some 1_000_000L; Some 2_000_000L; Some 3_000_000L ]
        && List.for_all
             (fun m -> m.Rt.section_entered_at_ms <> None)
             initial
        &&
        let original_entered =
          (List.nth initial 2).Rt.section_entered_at_ms
        in
        is_ok (Rt.touch_thread_recency_at runtime first 1_800_000_000_000L)
        && is_ok
             (Rs.move_thread_to_section runtime third (Some custom)
                (Some second)
              |> Result.map ignore)
        &&
        let moved = get_thread runtime third in
        moved.Rt.section_position = Some 1_500_000L
        && moved.Rt.section_entered_at_ms = original_entered
        && is_ok
             (Rs.move_thread_to_section runtime third (Some custom) None
              |> Result.map ignore)
        && (get_thread runtime third).Rt.section_position = Some 3_000_000L
        && List.for_all
             (fun (id, position) ->
               sql_exec home
                 (Printf.sprintf
                    "UPDATE threads SET section_position = %d WHERE id = %s"
                    position (Db.sql_text id)))
             [ (first, 1); (second, 2); (third, 3) ]
        && is_ok
             (Rs.move_thread_to_section runtime third (Some custom)
                (Some second)
              |> Result.map ignore)
        &&
        let reordered =
          match
            Db.query (state_db home) [ "id" ]
              (Printf.sprintf
                 "FROM threads WHERE thread_section_id = %s ORDER BY \
                  section_position, id"
                 (Db.sql_text custom))
          with
          | Ok rows ->
              List.map (function [ id ] -> Db.cell_string id | _ -> "") rows
          | Error _ -> []
        in
        reordered = [ first; third; second ]
        && (get_thread runtime third).Rt.section_position = Some 1_500_000L
        &&
        let unknown = "01984de2-8f74-7c91-a3b2-5c5e937cf320" in
        (match
           Rs.move_thread_to_section runtime third (Some unknown) None
         with
         | Error e -> e = "section " ^ unknown ^ " does not exist"
         | Ok _ -> false)
        && is_ok
             (Rs.move_thread_to_section runtime second (Some other) None
              |> Result.map ignore)
        && sql_exec home
             (Printf.sprintf
                "UPDATE threads SET section_entered_at_ms = 1 WHERE id = %s"
                (Db.sql_text third))
        && is_ok
             (Rs.move_thread_to_section runtime third (Some other)
                (Some second)
              |> Result.map ignore)
        &&
        let moved_across = get_thread runtime third in
        section_id_of moved_across = Some other
        && (match moved_across.Rt.section with
            | Some section -> section.Rt.section_name = Some "Other section"
            | None -> false)
        && moved_across.Rt.section_position = Some 500_000L
        && (match moved_across.Rt.section_entered_at_ms with
            | Some entered -> entered > 1L
            | None -> false)
        && (match Rs.move_thread_to_section runtime third None (Some second) with
            | Error e ->
                e = "before thread cannot be specified without a section"
            | Ok _ -> false)
        && is_ok
             (Rs.move_thread_to_section runtime third None None
              |> Result.map ignore)
        &&
        let cleared = get_thread runtime third in
        (cleared.Rt.section, cleared.Rt.section_position,
         cleared.Rt.section_entered_at_ms)
        = (None, None, None));
    pin "deleting_custom_section_preserves_threads_and_clears_section_ordering"
      (fun () ->
        let runtime, home, ids = runtime_with_threads "delete-section" 3 in
        let deleted_section =
          must
            (Rs.create_thread_section runtime "Research"
               (Some
                  (json_object
                     [ ("icon", J.String "folder");
                       ("color", J.String "purple") ])))
        in
        let retained_section =
          must (Rs.create_thread_section runtime "Planning" None)
        in
        List.for_all
          (fun (id, section_id) ->
            must (Rs.move_thread_to_section runtime id (Some section_id) None))
          [ (List.nth ids 0, deleted_section.Stores.section_id);
            (List.nth ids 1, deleted_section.Stores.section_id);
            (List.nth ids 2, retained_section.Stores.section_id) ]
        && ignore home = ()
        && must (Rs.delete_thread_section runtime deleted_section.Stores.section_id)
        && must (Rs.get_thread_section runtime deleted_section.Stores.section_id)
           = None
        && List.for_all
             (fun id ->
               let thread = get_thread runtime id in
               (thread.Rt.section, thread.Rt.section_position,
                thread.Rt.section_entered_at_ms)
               = (None, None, None))
             [ List.nth ids 0; List.nth ids 1 ]
        &&
        let retained = get_thread runtime (List.nth ids 2) in
        section_id_of retained = Some retained_section.Stores.section_id
        && (match retained.Rt.section with
            | Some section ->
                section.Rt.section_name = Some "Planning"
                && section.Rt.section_appearance = None
            | None -> false)
        && retained.Rt.section_position <> None
        && retained.Rt.section_entered_at_ms <> None);
    pin "concurrent_section_deletion_and_membership_moves_preserve_thread_invariants"
      (fun () ->
        let runtime, _home, ids = runtime_with_threads "conc-delete" 1 in
        let section =
          must (Rs.create_thread_section runtime "Research" None)
        in
        let id = List.nth ids 0 in
        must (Rs.delete_thread_section runtime section.Stores.section_id)
        && error_contains
             (Rs.move_thread_to_section runtime id
                (Some section.Stores.section_id) None)
             "does not exist"
        &&
        let thread = get_thread runtime id in
        (thread.Rt.section, thread.Rt.section_position,
         thread.Rt.section_entered_at_ms)
        = (None, None, None));
    pin "a_stale_read_cannot_erase_a_later_completion_or_another_mark"
      (fun () ->
        let runtime, home, ids = runtime_with_threads "read-state" 2 in
        let id = List.nth ids 0 and other = List.nth ids 1 in
        let state_of runtime id =
          List.assoc id (must (Rs.thread_read_states runtime [ id ]))
        in
        let baseline = state_of runtime id in
        baseline.Stores.first_unread_turn = None
        && sql_int home "count(*)" "FROM thread_read_receipts" = 0L
        && (match
              must
                (Rs.update_thread_read_state runtime other
                   baseline.Stores.read_revision Stores.Read_state_unread)
            with
            | Stores.Read_state_conflict _ -> true
            | _ -> false)
        &&
        let marked =
          match
            must
              (Rs.update_thread_read_state runtime id
                 baseline.Stores.read_revision Stores.Read_state_unread)
          with
          | Stores.Read_state_applied marked -> marked
          | _ -> failwith "could not mark an empty thread unread"
        in
        marked.Stores.first_unread_turn = Some ""
        && must
             (Rs.update_thread_read_state runtime id
                baseline.Stores.read_revision Stores.Read_state_read)
           = Stores.Read_state_conflict marked
        &&
        let marked_again =
          match
            must
              (Rs.update_thread_read_state runtime id
                 marked.Stores.read_revision Stores.Read_state_unread)
          with
          | Stores.Read_state_applied marked -> marked
          | _ -> failwith "could not mark again"
        in
        must
          (Rs.update_thread_read_state runtime id
             marked.Stores.read_revision Stores.Read_state_read)
        = Stores.Read_state_conflict marked_again
        &&
        let read =
          match
            must
              (Rs.update_thread_read_state runtime id
                 marked_again.Stores.read_revision Stores.Read_state_read)
          with
          | Stores.Read_state_applied read -> read
          | _ -> failwith "could not read at current revision"
        in
        read.Stores.first_unread_turn = None
        && must (Rs.publish_thread_attention runtime id "turn-1")
        &&
        let first = state_of runtime id in
        first.Stores.first_unread_turn = Some "turn-1"
        && not (must (Rs.publish_thread_attention runtime id "turn-1"))
        && state_of runtime id = first
        && must (Rs.publish_thread_attention runtime id "turn-2")
        &&
        let second = state_of runtime id in
        second.Stores.first_unread_turn = Some "turn-1"
        && second.Stores.read_revision <> first.Stores.read_revision
        && must
             (Rs.update_thread_read_state runtime id
                first.Stores.read_revision Stores.Read_state_read)
           = Stores.Read_state_conflict second
        && must
             (Rs.update_thread_read_state runtime id
                first.Stores.read_revision Stores.Read_state_unread)
           = Stores.Read_state_conflict second
        &&
        let read =
          match
            must
              (Rs.update_thread_read_state runtime id
                 second.Stores.read_revision Stores.Read_state_read)
          with
          | Stores.Read_state_applied read -> read
          | _ -> failwith "could not acknowledge both visible results"
        in
        read.Stores.first_unread_turn = None
        && not (must (Rs.publish_thread_attention runtime id "turn-2"))
        && state_of runtime id = read);
    pin "position_and_dedupe_survive_metadata_rebuild_restart_and_revert"
      (fun () ->
        let runtime, home, ids = runtime_with_threads "read-rebuild" 1 in
        let id = List.nth ids 0 in
        let metadata = test_metadata home id in
        let original_metadata = Rt.get_thread runtime id in
        must (Rs.publish_thread_attention runtime id "removed-turn")
        &&
        let before =
          List.assoc id (must (Rs.thread_read_states runtime [ id ]))
        in
        let removed =
          match
            must
              (Rs.update_thread_read_state runtime id
                 before.Stores.read_revision Stores.Read_state_read)
          with
          | Stores.Read_state_applied removed -> removed
          | _ -> failwith "could not retire the removed position"
        in
        removed.Stores.first_unread_turn = None
        && Rt.get_thread runtime id = original_metadata
        && sql_exec home
             (Printf.sprintf "DELETE FROM threads WHERE id = %s"
                (Db.sql_text id))
        && must (Rs.thread_read_states runtime [ id ]) = []
        && is_ok (Rt.upsert_thread runtime metadata)
        &&
        let reopened = runtime_of home in
        List.assoc id (must (Rs.thread_read_states reopened [ id ])) = removed
        && not (must (Rs.publish_thread_attention reopened id "removed-turn"))
        && List.assoc id (must (Rs.thread_read_states reopened [ id ]))
           = removed
        && must (Rs.publish_thread_attention reopened id "new-live-turn")
        && (List.assoc id (must (Rs.thread_read_states reopened [ id ])))
             .Stores.first_unread_turn
           = Some "new-live-turn"
        && is_ok (Rt.delete_thread reopened id)
        && not (must (Rs.publish_thread_attention reopened id "late"))
        && must
             (Rs.update_thread_read_state reopened id
                removed.Stores.read_revision Stores.Read_state_unread)
           = Stores.Read_state_unavailable);
    pin "records_completion_by_import_id" (fun () ->
        let home = temp_home "imports" in
        let runtime = runtime_of home in
        let success item_type source target =
          { Stores.success_item_type = item_type;
            Stores.success_cwd = None;
            Stores.success_source = Some source;
            Stores.success_target = Some target;
            Stores.success_title = None }
        in
        let failure =
          { Stores.failure_item_type = "MCP_SERVER_CONFIG";
            Stores.failure_error_type = None;
            Stores.failure_sub_error_type = Some "failed_to_copy_plugin_file";
            Stores.failure_stage = "import";
            Stores.failure_message = "failed";
            Stores.failure_cwd = None;
            Stores.failure_source = Some "broken" }
        in
        let successes =
          [ success "CONFIG" "settings.json" "config.toml";
            success "MCP_SERVER_CONFIG" "github" "github" ]
        in
        is_ok
          (Rs.record_external_agent_config_import_completed runtime "import-1"
             (Some "provider-1")
             [ success "CONFIG" "settings.json" "config.toml" ]
             [])
        && is_ok
             (Rs.record_external_agent_config_import_completed runtime
                "import-1" (Some "provider-2") successes [ failure ])
        && must
             (Rs.external_agent_config_import_details_record runtime
                "import-1")
           = Some
               { Stores.details_successes = successes;
                 Stores.details_failures = [ failure ] }
        && List.map
             (fun record ->
               ( record.Stores.history_import_id,
                 record.Stores.history_provider_id,
                 record.Stores.history_successes,
                 record.Stores.history_failures,
                 record.Stores.history_completed_at_ms > 0L ))
             (must (Rs.external_agent_config_import_history_records runtime))
           = [ ("import-1", Some "provider-2", successes, [ failure ], true) ]);
    pin "reads_all_history_records" (fun () ->
        let home = temp_home "imports-all" in
        let runtime = runtime_of home in
        is_ok
          (Rs.record_external_agent_config_import_completed runtime "import-1"
             None [] [])
        && is_ok
             (Rs.record_external_agent_config_import_completed runtime
                "import-2" None [] [])
        &&
        let records =
          List.sort
            (fun a b ->
              String.compare a.Stores.history_import_id
                b.Stores.history_import_id)
            (must (Rs.external_agent_config_import_history_records runtime))
        in
        List.map (fun r -> r.Stores.history_import_id) records
        = [ "import-1"; "import-2" ]);
    pin "retention_survives_reopen_and_bounds_count_and_bytes" (fun () ->
        let runtime, home, _ids = runtime_with_threads "guardian" 0 in
        let ids = ref [] in
        for i = 1 to Stores.max_guardian_review_records + 1 do
          let id = tid i in
          must (Rt.upsert_thread runtime (test_metadata home id));
          must
            (Rs.record_guardian_review_failure runtime
               (Rs.guardian_review_record_new id "{}"));
          ids := !ids @ [ id ]
        done;
        let reopened = runtime_of home in
        List.map
          (fun r -> r.Stores.guardian_thread_id)
          (must (Rs.list_guardian_review_records reopened))
        = List.tl !ids
        &&
        let id = List.hd !ids in
        for index = 0 to 11 do
          must
            (Rs.record_guardian_review_failure reopened
               (Rs.guardian_review_record_new id (string_of_int index)))
        done;
        List.map
          (fun r -> r.Stores.guardian_record)
          (List.filter
             (fun r -> r.Stores.guardian_thread_id = id)
             (must (Rs.list_guardian_review_records reopened)))
        = List.init 8 (fun i -> string_of_int (i + 4))
        &&
        let payload =
          String.make (Stores.max_guardian_review_bytes / 3) ' '
        in
        for _ = 1 to 4 do
          must
            (Rs.record_guardian_review_failure reopened
               (Rs.guardian_review_record_new id payload))
        done;
        List.map
          (fun r -> (r.Stores.guardian_thread_id, r.Stores.guardian_record))
          (must (Rs.list_guardian_review_records reopened))
        = [ (id, payload); (id, payload) ]);
    pin "deleting_an_actor_removes_evidence_and_rejects_late_captures"
      (fun () ->
        let runtime, home, ids = runtime_with_threads "guardian-delete" 1 in
        let id = List.nth ids 0 in
        let record =
          Rs.guardian_review_record_new id "private review context"
        in
        is_ok (Rs.record_guardian_review_failure runtime record)
        && sql_exec home
             (Printf.sprintf "DELETE FROM threads WHERE id = %s"
                (Db.sql_text id))
        &&
        let reopened = runtime_of home in
        must (Rs.list_guardian_review_records reopened) = []
        && not (is_ok (Rs.record_guardian_review_failure reopened record)));
    pin "concurrent_assignments_share_a_durable_alias" (fun () ->
        let home = temp_home "model-ids" in
        let a = runtime_of home in
        let b = runtime_of home in
        let session = tid 900 in
        let key =
          Rs.model_id_key_of_json "env" (J.String "first")
        in
        let left =
          must (Rs.sqlite_model_id_get_or_assign a session key)
        in
        let right =
          must (Rs.sqlite_model_id_get_or_assign b session key)
        in
        left = right
        &&
        let second = Rs.model_id_key_of_json "env" (J.String "second") in
        let next = must (Rs.sqlite_model_id_get_or_assign b session second) in
        left <> next
        && must (Rs.sqlite_model_id_lookup a session key) = Some left
        &&
        let maps = must (Rs.sqlite_model_id_snapshot a session) in
        List.length maps = 1
        && (List.hd maps).Rs.map_keys = [ key.Rs.key_key; second.Rs.key_key ]);
    pin "a_fork_inherits_every_namespace_and_assigns_independently"
      (fun () ->
        let store = Rs.memory_model_id_store_new () in
        let parent_session = tid 901 in
        let parent =
          Rs.session_model_id_mapping_new parent_session
            (Ok (Rs.Model_id_memory_store store))
        in
        List.iter
          (fun kind ->
            ignore
              (must
                 (Rs.memory_model_id_get_or_assign store parent_session
                    (Rs.model_id_key_of_json kind (J.String "shared")))))
          [ "env"; "file" ];
        let inherited = Rs.memory_model_id_snapshot store parent_session in
        let saved =
          J.to_string
            (J.Array (List.map Rs.model_id_map_to_json inherited))
        in
        (match J.of_string_result saved with
         | Ok (J.Array values) ->
             List.map
               (fun value -> must (Rs.model_id_map_of_json value))
               values
             = inherited
         | _ -> false)
        &&
        let home = temp_home "model-fork" in
        let destination = runtime_of home in
        let occupied = tid 902 in
        let existing = [ List.nth inherited 1 ] in
        is_ok (Rs.sqlite_model_id_initialize destination occupied existing)
        && not
             (is_ok
                (Rs.session_model_id_mapping_fork parent occupied
                   (Rs.Model_id_sqlite_store destination)))
        && must (Rs.sqlite_model_id_snapshot destination occupied) = existing
        &&
        let fork_session = tid 903 in
        let fork =
          must
            (Rs.session_model_id_mapping_fork parent fork_session
               (Rs.Model_id_sqlite_store destination))
        in
        fork.Rs.mapping_session_id = fork_session
        && must (Rs.sqlite_model_id_snapshot destination fork_session)
           = inherited
        && is_ok
             (Rs.sqlite_model_id_get_or_assign destination fork_session
                (Rs.model_id_key_of_json "file" (J.String "child-only"))
              |> Result.map ignore)
        && Rs.memory_model_id_snapshot store parent_session = inherited);
    pin "get_threads_preserves_valid_metadata_across_batches" (fun () ->
        let runtime, home, _ids = runtime_with_threads "get-threads" 0 in
        let ids = List.init 1001 (fun i -> tid (i + 1)) in
        let expected = ref [] in
        List.iter
          (fun id ->
            let metadata = test_metadata home id in
            let metadata =
              { metadata with
                Rt.base =
                  { metadata.Rt.base with
                    Db.title = "Title for " ^ id;
                    Db.name = Some ("Name for " ^ id) } }
            in
            must (Rt.upsert_thread runtime metadata);
            expected := (id, get_thread runtime id) :: !expected)
          [ List.nth ids 0; List.nth ids 1000 ];
        let invalid = test_metadata home (List.nth ids 1) in
        is_ok (Rt.upsert_thread runtime invalid)
        && sql_exec home
             (Printf.sprintf
                "UPDATE threads SET created_at_ms = %Ld WHERE id = %s"
                Int64.max_int (Db.sql_text (List.nth ids 1)))
        && not (is_ok (Rt.get_thread runtime (List.nth ids 1)))
        &&
        let result = must (Rs.get_threads runtime (ids @ [ List.nth ids 0 ])) in
        List.length result = 2
        && List.for_all
             (fun (id, metadata) -> List.assoc_opt id result = Some metadata)
             !expected
        && must (Rs.get_threads runtime []) = []);
    pin "remote_control_enrollment_round_trips_by_target_and_account"
      (fun () ->
        let home = temp_home "remote" in
        let runtime = runtime_of home in
        let url = "wss://example.com/backend-api/wham/remote/control/server" in
        let enrollment account server_id environment_id server_name enabled =
          { Stores.enrollment_websocket_url = url;
            Stores.enrollment_account_id = account;
            Stores.enrollment_app_server_client_name = Some "desktop-client";
            Stores.enrollment_server_id = server_id;
            Stores.enrollment_environment_id = environment_id;
            Stores.enrollment_server_name = server_name;
            Stores.enrollment_remote_control_enabled = Some enabled }
        in
        let first =
          enrollment "account-a" "srv_e_first" "env_first" "first-server"
            false
        in
        is_ok (Rs.upsert_remote_control_enrollment runtime first)
        && is_ok
             (Rs.upsert_remote_control_enrollment runtime
                (enrollment "account-b" "srv_e_second" "env_second"
                   "second-server" true))
        && must
             (Rs.get_remote_control_enrollment runtime url "account-a"
                (Some "desktop-client"))
           = Some first
        && must
             (Rs.get_remote_control_enrollment runtime url "account-missing"
                (Some "desktop-client"))
           = None
        && must
             (Rs.get_remote_control_enrollment runtime url "account-a"
                (Some "other-client"))
           = None);
    pin "delete_remote_control_enrollment_removes_only_matching_entry"
      (fun () ->
        let home = temp_home "remote-delete" in
        let runtime = runtime_of home in
        let url = "wss://example.com/backend-api/wham/remote/control/server" in
        let enrollment account server_id environment_id server_name enabled =
          { Stores.enrollment_websocket_url = url;
            Stores.enrollment_account_id = account;
            Stores.enrollment_app_server_client_name = None;
            Stores.enrollment_server_id = server_id;
            Stores.enrollment_environment_id = environment_id;
            Stores.enrollment_server_name = server_name;
            Stores.enrollment_remote_control_enabled = Some enabled }
        in
        let second =
          enrollment "account-b" "srv_e_second" "env_second" "second-server"
            true
        in
        is_ok
          (Rs.upsert_remote_control_enrollment runtime
             (enrollment "account-a" "srv_e_first" "env_first"
                "first-server" false))
        && is_ok (Rs.upsert_remote_control_enrollment runtime second)
        && must
             (Rs.delete_remote_control_enrollment runtime url "account-a"
                None)
           = 1
        && must (Rs.get_remote_control_enrollment runtime url "account-a" None)
           = None
        && must (Rs.get_remote_control_enrollment runtime url "account-b" None)
           = Some second);
    pin "migration_preserves_legacy_remote_control_preference_as_null"
      (fun () ->
        let home = temp_home "remote-legacy" in
        let db = state_db home in
        let legacy =
          List.filter (fun m -> m.M.version <= 36) M.state_migrations
        in
        let script =
          Db.sqlx_migrations_ddl ^ "\nBEGIN IMMEDIATE;\n"
          ^ String.concat ""
              (List.map
                 (fun m ->
                   Printf.sprintf
                     "%s\nINSERT INTO _sqlx_migrations (version, \
                      description, success, checksum, execution_time) \
                      VALUES (%d, %s, 1, x'%s', 0);\n"
                     m.M.sql m.M.version (Db.sql_text m.M.description)
                     m.M.checksum_hex)
                 legacy)
          ^ "COMMIT;\n"
        in
        is_ok (Db.exec_sql db script)
        && is_ok
             (Db.exec_sql db
                "INSERT INTO remote_control_enrollments (websocket_url, \
                 account_id, app_server_client_name, server_id, \
                 environment_id, server_name, updated_at) VALUES \
                 ('wss://example.com/backend-api/wham/remote/control/server', \
                 'account-a', 'desktop-client', 'srv_e_first', 'env_first', \
                 'first-server', 1)")
        &&
        let runtime = runtime_of home in
        match
          must
            (Rs.get_remote_control_enrollment runtime
               "wss://example.com/backend-api/wham/remote/control/server"
               "account-a" (Some "desktop-client"))
        with
        | Some enrollment ->
            enrollment.Stores.enrollment_remote_control_enabled = None
        | None -> false);
    pin "backfill_state_persists_progress_and_completion" (fun () ->
        let home = temp_home "backfill" in
        let runtime = runtime_of home in
        let initial = must (Rs.get_backfill_state runtime) in
        initial.Db.backfill_status = "pending"
        && initial.Db.last_watermark = None
        && initial.Db.last_success_at = None
        && is_ok (Rs.mark_backfill_running runtime)
        && is_ok
             (Rs.checkpoint_backfill runtime
                "sessions/2026/01/27/rollout-a.jsonl")
        &&
        let running = must (Rs.get_backfill_state runtime) in
        running.Db.backfill_status = "running"
        && running.Db.last_watermark
           = Some "sessions/2026/01/27/rollout-a.jsonl"
        && running.Db.last_success_at = None
        && is_ok
             (Rs.mark_backfill_complete runtime
                (Some "sessions/2026/01/28/rollout-b.jsonl"))
        &&
        let completed = must (Rs.get_backfill_state runtime) in
        completed.Db.backfill_status = "complete"
        && completed.Db.last_watermark
           = Some "sessions/2026/01/28/rollout-b.jsonl"
        && completed.Db.last_success_at <> None);
    pin "get_backfill_state_succeeds_while_another_connection_holds_writer_slot"
      (fun () ->
        let home = temp_home "backfill-lock" in
        let runtime = runtime_of home in
        let db = state_db home in
        let read_fd, write_fd = Unix.pipe () in
        let pid =
          Unix.create_process "sqlite3"
            [| "sqlite3"; "-batch"; db |]
            read_fd Unix.stdout Unix.stderr
        in
        Unix.close read_fd;
        let writer = Unix.out_channel_of_descr write_fd in
        output_string writer
          "BEGIN IMMEDIATE;\nUPDATE backfill_state SET updated_at = \
           updated_at;\n";
        flush writer;
        Unix.sleepf 0.2;
        let state = Rs.get_backfill_state runtime in
        output_string writer "ROLLBACK;\n.quit\n";
        flush writer;
        close_out writer;
        ignore (Unix.waitpid [] pid);
        match state with
        | Ok state ->
            state.Db.backfill_status = "pending"
            && state.Db.last_watermark = None
            && state.Db.last_success_at = None
        | Error _ -> false);
    pin "get_backfill_state_repairs_a_missing_singleton_row" (fun () ->
        let home = temp_home "backfill-repair" in
        let runtime = runtime_of home in
        sql_exec home "DELETE FROM backfill_state WHERE id = 1"
        &&
        let state = must (Rs.get_backfill_state runtime) in
        state.Db.backfill_status = "pending"
        && state.Db.last_watermark = None
        && state.Db.last_success_at = None
        && sql_int home "COUNT(*)" "FROM backfill_state WHERE id = 1" = 1L);
    pin "backfill_claim_is_singleton_until_stale_and_blocked_when_complete"
      (fun () ->
        let home = temp_home "backfill-claim" in
        let runtime = runtime_of home in
        must (Rs.try_claim_backfill runtime 3600)
        && not (must (Rs.try_claim_backfill runtime 3600))
        && sql_exec home
             (Printf.sprintf
                "UPDATE backfill_state SET status = 'running', updated_at \
                 = %Ld WHERE id = 1"
                (Int64.sub (Db.now_secs ()) 10_000L))
        && must (Rs.try_claim_backfill runtime 10)
        && is_ok (Rs.mark_backfill_complete runtime None)
        && not (must (Rs.try_claim_backfill runtime 3600)));
    pin "backup_moves_only_requested_runtime_db_files_to_backup_folder"
      (fun () ->
        let home = temp_home "backup" in
        let runtime_paths = Rs.runtime_db_paths home in
        let write path =
          let oc = open_out_bin path in
          output_string oc path;
          close_out oc
        in
        let expected_paths =
          List.concat_map
            (fun spec ->
              List.map
                (fun path ->
                  write path;
                  path)
                [ spec.Rs.rdb_path;
                  spec.Rs.rdb_path ^ "-wal";
                  spec.Rs.rdb_path ^ "-shm" ])
            runtime_paths
        in
        let failed_db_path = Db.db_path ~codex_home:home Db.Db_logs in
        let failed_paths =
          [ failed_db_path; failed_db_path ^ "-wal"; failed_db_path ^ "-shm" ]
        in
        let result, report =
          Rs.collect_runtime_db_backups (fun () ->
              Rs.backup_runtime_db_for_fresh_start failed_db_path)
        in
        let backups = must result in
        report = backups
        && List.length backups = List.length failed_paths
        && List.for_all (fun path -> not (Sys.file_exists path)) failed_paths
        && List.for_all
             (fun path ->
               List.mem path failed_paths || Sys.file_exists path)
             expected_paths
        && List.for_all
             (fun backup ->
               contains backup.Db.rdb_backup_path
                 (Filename.concat home Db.db_backup_dir_name)
               && Sys.file_exists backup.Db.rdb_backup_path)
             backups);
    pin "backup_replaces_blocking_sqlite_home_file" (fun () ->
        let temp = temp_home "backup-blocking" in
        let sqlite_home = Filename.concat temp "sqlite-home" in
        let oc = open_out_bin sqlite_home in
        output_string oc "not-a-directory";
        close_out oc;
        let backups =
          must
            (Rs.backup_runtime_db_for_fresh_start
               (Filename.concat sqlite_home Db.state_db_filename))
        in
        List.length backups = 1
        && (Unix.stat sqlite_home).Unix.st_kind = Unix.S_DIR
        && contains (List.hd backups).Db.rdb_backup_path
             (Filename.concat temp ("sqlite-home." ^ Db.db_backup_dir_name))
        && Sys.file_exists (List.hd backups).Db.rdb_backup_path);
    pin "sqlite_error_detail_classifies_lock_errors" (fun () ->
        Db.sqlite_error_detail_is_lock "database is locked"
        && Db.sqlite_error_detail_is_lock "database is busy");
    pin "runtime_db_path_for_corruption_error_returns_failed_database_path"
      (fun () ->
        let home = temp_home "corruption" in
        let path = Db.db_path ~codex_home:home Db.Db_state in
        let oc = open_out_bin path in
        output_string oc "not sqlite";
        close_out oc;
        match Rs.init_runtime ~codex_home:home ~provider:"openai" with
        | Ok _ -> false
        | Error error ->
            Rs.runtime_db_path_for_corruption_error error = Some path);
    pin "runtime_db_path_for_corruption_error_ignores_corrupt_word_in_path"
      (fun () ->
        let error =
          { Rs.init_error_label = "state DB";
            Rs.init_error_operation = "open";
            Rs.init_error_path = "/tmp/sqlite_corrupt/state_5.sqlite";
            Rs.init_error_source = "permission denied" }
        in
        Rs.runtime_db_path_for_corruption_error error = None);
    pin "classifies_extended_sqlite_codes" (fun () ->
        Telemetry.classify_sqlite_code "5" = "busy"
        && Telemetry.classify_sqlite_code "6" = "locked"
        && Telemetry.classify_sqlite_code "2067" = "constraint");
    pin "open_state_sqlite_tolerates_newer_applied_migrations" (fun () ->
        let home = temp_home "newer-migrations" in
        let _runtime = runtime_of home in
        sql_exec home
          "INSERT INTO _sqlx_migrations (version, description, success, \
           checksum, execution_time) VALUES (9999, 'future migration', 1, \
           x'01020304', 1)"
        && is_ok
             (Rs.init_runtime ~codex_home:home ~provider:"test-provider"
              |> Result.map ignore)
        && sql_int home "COUNT(*)"
             "FROM _sqlx_migrations WHERE version = 9999"
           = 1L);
    pin "init_restores_independent_thread_timestamp_maxima" (fun () ->
        let runtime, home, _ids = runtime_with_threads "maxima" 0 in
        List.for_all
          (fun (id, updated, recency) ->
            is_ok (Rt.upsert_thread runtime (test_metadata home id))
            && sql_exec home
                 (Printf.sprintf
                    "UPDATE threads SET updated_at_ms = %d, recency_at_ms \
                     = %d WHERE id = %s"
                    updated recency (Db.sql_text id)))
          [ (tid 101, 3_000, 1_000); (tid 102, 1_000, 4_000) ]
        &&
        let reopened = runtime_of home in
        Rt.allocate_thread_updated_at reopened 3_000L = 3_001L
        && Rt.allocate_thread_recency_at reopened 4_000L = 4_001L);
  ]

let check_count = List.length checks
