(* Completeness round 46 (2026-12-25), protocol line:
   inherent-method body if census and registry
   agreement, protocol/rollout/state cluster.
   Method and semantics in
   codex_inherent_body_if_surface.ml.  Layer: the
   if lens of the round-38 body occurrence census
   bodied in part -- the three core crates whole,
   569 of 840 occurrences in 274 inherent bodies
   (66 files; keyword if 517, else_if 11,
   match_guard 33, matches_guard 8; condition
   comparison 135, let 111, method_call 109, logic
   79, negation 54, let_chain 29, path 18, call
   11, field 9, macro 8, question 6; branch
   no_else 445, else_block 72, else_if 11,
   guard_arm 33, guard_macro 8).  The remaining
   271 if occurrences sit in app-server-protocol
   118, utils/path-uri 80, history 44, prompts 13,
   utils/absolute-path 8, utils/json-equality 4
   and utils/model-facing-id 4.  With the macro
   (324), loop/transfer (659), effect (569), match
   (366), state-question (642) and let (1,738)
   clusters bodied, primary body occurrences
   remaining are 590 of 5,457: if 271, question
   319.  The count is a raw occurrence sum across
   lenses, including already-bodied assert
   occurrences with no equivalent deduction;
   secondary overlapping lenses stay registered in
   the round-38 census and are never added in.
   ococ overlap registered only; nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_if_surface

let entries = Codex_inherent_body_if_registry.entries

let let_entries = Codex_inherent_body_let_registry.entries

let let_state_entries =
  Codex_inherent_body_let_state_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  ic_total : int;
  ic_bodies : int;
  ic_primary_total : int;
  ic_macro_bodied : int;
  ic_loop_transfer_bodied : int;
  ic_effect_bodied : int;
  ic_match_bodied : int;
  ic_question_bodied : int;
  ic_let_bodied : int;
  ic_bodied : int;
  ic_primary_remaining : int;
  ic_lens_total : int;
}

let cluster_census =
  { ic_total = 569;
    ic_bodies = 274;
    ic_primary_total = 5457;
    ic_macro_bodied = 324;
    ic_loop_transfer_bodied = 659;
    ic_effect_bodied = 569;
    ic_match_bodied = 366;
    ic_question_bodied = 642;
    ic_let_bodied = 1738;
    ic_bodied = 569;
    ic_primary_remaining = 590;
    ic_lens_total = 840 }

(* Remaining primary lenses after the macro,
   loop/transfer, effect, match, state-question,
   let and core-if clusters, in round-38 lens
   order. *)
let remaining_by_lens = [ ("if", 271); ("question", 319) ]

(* If occurrences per crate over the whole lens:
   protocol, rollout and state bodied this round,
   the rest registered by lens. *)
let crate_census =
  [ ("state", 231); ("protocol", 211);
    ("rollout", 127); ("app-server-protocol", 118);
    ("utils/path-uri", 80); ("history", 44);
    ("prompts", 13); ("utils/absolute-path", 8);
    ("utils/json-equality", 4);
    ("utils/model-facing-id", 4);
    ("utils/output-truncation", 0);
    ("utils/string", 0); ("utils/redacted-string", 0) ]

let cluster_crate_census =
  [ ("protocol", 211); ("rollout", 127); ("state", 231) ]

let file_census =
  [ ("protocol", "src/permissions.rs", 71);
    ("rollout", "src/recorder.rs", 60);
    ("state", "src/model/thread_metadata.rs", 38);
    ("state", "src/runtime/memories.rs", 38);
    ("protocol", "src/models.rs", 25);
    ("protocol", "src/models/executed_tool_calls.rs", 23);
    ("state", "src/runtime/threads.rs", 18);
    ("state", "src/runtime/thread_attachments.rs", 15);
    ("state", "src/sqlite.rs", 15);
    ("protocol", "src/protocol.rs", 14);
    ("state", "src/sqlite/private.rs", 14);
    ("state", "src/runtime/projects.rs", 13);
    ("rollout", "src/image_fields.rs", 12);
    ("rollout", "src/reverse_jsonl_scanner.rs", 12);
    ("state", "src/runtime/logs.rs", 11);
    ("protocol", "src/permissions/enforcement.rs", 8);
    ("protocol", "src/permissions/target.rs", 8);
    ("state", "src/nfs_migration.rs", 8);
    ("state", "src/runtime.rs", 8);
    ("state", "src/runtime/thread_section_order.rs", 8);
    ("protocol", "src/openai_models/guardian.rs", 7);
    ("protocol", "src/permissions/local_aliases.rs", 7);
    ("rollout", "src/writer_lock.rs", 7);
    ("state", "src/nfs_migration/replacement.rs", 7);
    ("state", "src/sqlite/rollout_images.rs", 7);
    ("rollout", "src/compression.rs", 6);
    ("rollout", "src/rollout_reference_index.rs", 6);
    ("state", "src/log_db.rs", 6);
    ("state", "src/runtime/goals.rs", 6);
    ("protocol", "src/legacy_events.rs", 5);
    ("protocol", "src/permissions/protected_targets.rs", 5);
    ("state", "src/runtime/logs_maintenance.rs", 5);
    ("protocol", "src/agent_path.rs", 4);
    ("protocol", "src/approvals.rs", 4);
    ("protocol", "src/budget_units.rs", 4);
    ("protocol", "src/error.rs", 4);
    ("protocol", "src/permissions/path_access.rs", 4);
    ("rollout", "src/persistence_metrics.rs", 4);
    ("state", "src/runtime/queued_items.rs", 4);
    ("protocol", "src/openai_models.rs", 3);
    ("protocol", "src/permissions/deny_read_validator.rs", 3);
    ("protocol", "src/request_country.rs", 3);
    ("protocol", "src/response_item_id.rs", 3);
    ("rollout", "src/compression/read_metrics.rs", 3);
    ("rollout", "src/list.rs", 3);
    ("rollout", "src/model_context.rs", 3);
    ("rollout", "src/seekable_reader.rs", 3);
    ("protocol", "src/items.rs", 2);
    ("protocol", "src/models/mcp_content.rs", 2);
    ("rollout", "src/rollout_file_name.rs", 2);
    ("state", "src/runtime/memory_versions.rs", 2);
    ("state", "src/runtime/thread_sections.rs", 2);
    ("protocol", "src/capabilities.rs", 1);
    ("protocol", "src/tool_name.rs", 1);
    ("rollout", "src/compression/error_metrics.rs", 1);
    ("rollout", "src/image_envelope.rs", 1);
    ("rollout", "src/images.rs", 1);
    ("rollout", "src/list_files.rs", 1);
    ("rollout", "src/ordinal.rs", 1);
    ("rollout", "src/search/snippet_matcher.rs", 1);
    ("state", "src/model/thread_metadata_builder.rs", 1);
    ("state", "src/runtime/model_ids.rs", 1);
    ("state", "src/runtime/reclamation.rs", 1);
    ("state", "src/runtime/thread_metadata.rs", 1);
    ("state", "src/runtime/thread_read_state.rs", 1);
    ("state", "src/sqlite/validation.rs", 1)]

let keyword_census =
  [ ("if", 517); ("else_if", 11); ("match_guard", 33);
    ("matches_guard", 8) ]

let condition_census =
  [ ("comparison", 135); ("let", 111);
    ("method_call", 109); ("logic", 79);
    ("negation", 54); ("let_chain", 29); ("path", 18);
    ("call", 11); ("field", 9); ("macro", 8);
    ("question", 6) ]

let branch_census =
  [ ("no_else", 445); ("else_block", 72);
    ("else_if", 11); ("guard_arm", 33);
    ("guard_macro", 8) ]

let callee_census =
  [ ("is_empty", 28); ("is_some_and", 14);
    ("is_some", 12); ("is_none", 8) ]

let count_where pred xs =
  List.fold_left
    (fun acc x -> if pred x then acc + 1 else acc)
    0 xs

let entry_crate (crate, _, _, _, _, _, _, _, _) = crate
let entry_file (_, file, _, _, _, _, _, _, _) = file

let entry_keyword (_, _, _, _, _, _, keyword, _, _) =
  keyword

let entry_form (_, _, _, _, _, _, _, form, _) = form
let entry_text (_, _, _, _, _, _, _, _, text) = text

let form_part index entry =
  match String.split_on_char '/' (entry_form entry) with
  | parts -> (
      try List.nth parts index with _ -> "")

let body_keys entries =
  List.sort_uniq compare
    (List.map
       (fun (crate, file, _, method_line, _, _, _, _, _) ->
         (crate, file, method_line))
       entries)

let in_cluster crate =
  crate = "protocol" || crate = "rollout"
  || crate = "state"

let checks =
  [ ( "registry total, bodies and keywords",
      List.length entries = cluster_census.ic_total
      && List.length (body_keys entries)
         = cluster_census.ic_bodies
      && List.for_all
           (fun e ->
             Surface.keyword_of_name (entry_keyword e)
             <> None
             && Surface.branch_of_name (form_part 1 e)
                <> None)
           entries );
    ( "per-method agreement with body registry",
      List.for_all
        (fun (crate, file, line, self_type, name, _, _, _,
              counts) ->
          count_where
            (fun (crate', file', _, method_line, _,
                  method_name, _, _, _) ->
              crate' = crate && file' = file
              && method_line = line && method_name = name)
            entries
          = (if in_cluster crate then
               Body.count_of counts "if"
             else 0)
          && self_type <> "")
        all_bodies
      && List.for_all
           (fun (crate, file, _, method_line, self_type,
                 method_name, _, _, _) ->
             in_cluster crate
             && List.exists
                  (fun (crate', file', line, self_type', name,
                        _, _, _, _) ->
                    crate' = crate && file' = file
                    && line = method_line
                    && self_type' = self_type
                    && name = method_name)
                  all_bodies)
           entries );
    ( "remaining primary arithmetic",
      cluster_census.ic_primary_total
      - cluster_census.ic_macro_bodied
      - cluster_census.ic_loop_transfer_bodied
      - cluster_census.ic_effect_bodied
      - cluster_census.ic_match_bodied
      - cluster_census.ic_question_bodied
      - cluster_census.ic_let_bodied
      - cluster_census.ic_bodied
      = cluster_census.ic_primary_remaining
      && List.fold_left
           (fun acc (_, n) -> acc + n)
           0 remaining_by_lens
         = cluster_census.ic_primary_remaining
      && List.for_all
           (fun (name, _) -> Body.lens_is_primary name)
           remaining_by_lens );
    ( "if lens accounting per crate",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.ic_lens_total
      && List.for_all
           (fun (crate, n) ->
             List.fold_left
               (fun acc (crate', _, _, _, _, _, _, _, counts) ->
                 if crate' = crate then
                   acc + Body.count_of counts "if"
                 else acc)
               0 all_bodies
             = n)
           crate_census
      && List.for_all
           (fun (crate, n) ->
             count_where
               (fun e -> entry_crate e = crate)
               entries
             = n)
           cluster_crate_census
      && cluster_census.ic_bodied
         + List.fold_left
             (fun acc (_, n) -> acc + n)
             0
             (List.filter
                (fun (crate, _) -> not (in_cluster crate))
                crate_census)
         = cluster_census.ic_lens_total );
    ( "per-file census",
      List.fold_left (fun acc (_, _, n) -> acc + n) 0
        file_census
      = cluster_census.ic_total
      && List.length file_census = 66
      && List.for_all
           (fun (crate, file, n) ->
             count_where
               (fun e ->
                 entry_crate e = crate
                 && entry_file e = file)
               entries
             = n)
           file_census );
    ( "keyword census and guard branches",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        keyword_census
      = cluster_census.ic_total
      && List.for_all
           (fun (keyword, n) ->
             count_where
               (fun e -> entry_keyword e = keyword)
               entries
             = n)
           keyword_census
      && List.for_all
           (fun e ->
             (entry_keyword e = "match_guard")
             = (form_part 1 e = "guard_arm")
             && (entry_keyword e = "matches_guard")
                = (form_part 1 e = "guard_macro"))
           entries );
    ( "condition census and parser agreement",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        condition_census
      = cluster_census.ic_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> form_part 0 e = form)
               entries
             = n)
           condition_census
      && List.for_all
           (fun e ->
             Surface.condition_form_name (entry_text e)
             = form_part 0 e)
           entries );
    ( "branch census and else lens closure",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        branch_census
      = cluster_census.ic_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> form_part 1 e = form)
               entries
             = n)
           branch_census
      && count_where
           (fun e -> entry_keyword e = "else_if")
           entries
         = count_where
             (fun e -> form_part 1 e = "else_if")
             entries
      && List.fold_left
           (fun acc (crate, _, _, _, _, _, _, _, counts) ->
             if in_cluster crate then
               acc + Body.count_of counts "else"
             else acc)
           0 all_bodies
         = 161
      && count_where
           (fun e -> form_part 1 e = "else_block")
           entries
         + count_where
             (fun e -> form_part 1 e = "else_if")
             entries
         + count_where
             (fun (_, _, _, _, _, _, keyword, _, _) ->
               keyword = "let_else")
             let_entries
         + count_where
             (fun (_, _, _, _, _, _, keyword, _, _) ->
               keyword = "let_else")
             let_state_entries
         = 161 );
    ( "if-let secondary lens and let segments",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if in_cluster crate then
            acc + Body.count_of counts "if_let"
          else acc)
        0 all_bodies
      = 130
      && count_where
           (fun e -> Surface.opens_with_let (entry_text e))
           entries
         = 130
      && count_where
           (fun e ->
             Surface.let_segment_count (entry_text e) > 0)
           entries
         = 140
      && count_where
           (fun e ->
             Surface.let_segment_count (entry_text e) > 0
             && not (Surface.opens_with_let (entry_text e)))
           entries
         = 10
      && List.for_all
           (fun (crate, file, line, _, name, _, _, _, counts) ->
             (not (in_cluster crate))
             || count_where
                  (fun (crate', file', _, method_line, _,
                        method_name, _, _, text) ->
                    crate' = crate && file' = file
                    && method_line = line
                    && method_name = name
                    && Surface.opens_with_let text)
                  entries
                = Body.count_of counts "if_let")
           all_bodies );
    ( "chain shape",
      count_where
        (fun e ->
          form_part 0 e = "let_chain"
          && Surface.chain_length (entry_text e) = 2)
        entries
      = 22
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.chain_length (entry_text e) = 3)
           entries
         = 7
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.let_segment_count (entry_text e)
                = 1)
           entries
         = 22
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.let_segment_count (entry_text e)
                = 2)
           entries
         = 7
      && List.for_all
           (fun e ->
             form_part 0 e <> "let"
             || Surface.chain_length (entry_text e) = 1)
           entries );
    ( "guard and macro shapes",
      count_where
        (fun e ->
          entry_keyword e = "match_guard"
          || entry_keyword e = "matches_guard")
        entries
      = 41
      && count_where
           (fun e ->
             form_part 0 e = "macro"
             && Surface.macro_name_of (entry_text e)
                = "matches")
           entries
         = 6
      && count_where
           (fun e ->
             form_part 0 e = "macro"
             && Surface.macro_name_of (entry_text e) = "cfg")
           entries
         = 2
      && count_where
           (fun e ->
             form_part 0 e = "negation"
             && Surface.contains_word "matches"
                  (entry_text e))
           entries
         = 8
      && List.for_all
           (fun e ->
             (entry_keyword e <> "match_guard"
              && entry_keyword e <> "matches_guard")
             || not
                  (Surface.has_else_branch
                     (match
                        Surface.branch_of_name
                          (form_part 1 e)
                      with
                      | Some branch -> branch
                      | None -> Surface.No_else)))
           entries );
    ( "busiest body, callees, await and question",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if in_cluster crate then
            max acc (Body.count_of counts "if")
          else acc)
        0 all_bodies
      = 32
      && count_where
           (fun (_, _, _, _, self_type, name, _, _, _) ->
             self_type = "ThreadMetadata"
             && name = "diff_fields")
           entries
         = 32
      && List.for_all
           (fun (name, n) ->
             count_where
               (fun e ->
                 form_part 0 e = "method_call"
                 && Surface.callee_name (entry_text e) = name)
               entries
             = n)
           callee_census
      && count_where
           (fun e ->
             Surface.contains_word "await" (entry_text e))
           entries
         = 36
      && count_where
           (fun e ->
             Surface.contains_word "matches" (entry_text e))
           entries
         = 25 ) ]

let check_count = List.length checks
