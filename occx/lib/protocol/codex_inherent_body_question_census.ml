(* Completeness round 42 (2026-12-25), protocol line:
   inherent-method body question census and registry
   agreement.  Method and semantics in
   codex_inherent_body_question_surface.ml.  Layer:
   one primary lens of the round-38 body occurrence
   census bodied in part -- the question lens's state
   cluster, 642 of 961 occurrences in 168 of state's
   294 inherent bodies (31 files; operand await 339,
   method_call 199, call 94, ident 10; continuation
   semicolon 426, comma 89, chain 47, close_paren 39,
   open_brace 22, close_brace 9, else 4, logic 2,
   assign 2, operator 2; error family anyhow 597 in
   155 bodies, io 45 in 13).  The other 319 question
   occurrences stay registered by lens (rollout 94,
   utils/path-uri 62, protocol 53, prompts 33,
   utils/json-equality 33, history 22,
   app-server-protocol 13, utils/absolute-path 5,
   utils/model-facing-id 4).  With the macro (324),
   loop/transfer (659), effect (569) and match (366)
   clusters bodied, primary body occurrences remaining
   are 2,897 of 5,457: let 1,738, if 840, question
   319.  The count is a raw occurrence sum across
   lenses, including already-bodied assert occurrences
   with no equivalent deduction; secondary overlapping
   lenses stay registered in the round-38 census and
   are never added in.  ococ overlap registered only;
   nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_question_surface

let entries = Codex_inherent_body_question_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  qt_total : int;
  qt_bodies : int;
  qt_primary_total : int;
  qt_macro_bodied : int;
  qt_loop_transfer_bodied : int;
  qt_effect_bodied : int;
  qt_match_bodied : int;
  qt_bodied : int;
  qt_primary_remaining : int;
  qt_lens_total : int;
}

let cluster_census =
  { qt_total = 642;
    qt_bodies = 168;
    qt_primary_total = 5457;
    qt_macro_bodied = 324;
    qt_loop_transfer_bodied = 659;
    qt_effect_bodied = 569;
    qt_match_bodied = 366;
    qt_bodied = 642;
    qt_primary_remaining = 2897;
    qt_lens_total = 961 }

(* Remaining primary lenses after the macro,
   loop/transfer, effect, match and state-question
   clusters, in round-38 lens order. *)
let remaining_by_lens =
  [ ("let", 1738); ("if", 840); ("question", 319) ]

(* Question occurrences per crate over the whole lens:
   state bodied this round, the rest remaining. *)
let crate_census =
  [ ("state", 642); ("rollout", 94);
    ("utils/path-uri", 62); ("protocol", 53);
    ("prompts", 33); ("utils/json-equality", 33);
    ("history", 22); ("app-server-protocol", 13);
    ("utils/absolute-path", 5);
    ("utils/model-facing-id", 4) ]

let file_census =
  [ ("src/runtime/memories.rs", 92);
    ("src/runtime/projects.rs", 68);
    ("src/runtime/threads.rs", 61);
    ("src/nfs_migration.rs", 47);
    ("src/nfs_migration/replacement.rs", 41);
    ("src/model/thread_metadata.rs", 39);
    ("src/runtime/thread_attachments.rs", 38);
    ("src/sqlite/rollout_images.rs", 30);
    ("src/runtime/logs.rs", 24);
    ("src/runtime/goals.rs", 19);
    ("src/runtime/queued_items.rs", 18);
    ("src/runtime/thread_section_order.rs", 17);
    ("src/runtime/external_agent_config_imports.rs", 16);
    ("src/sqlite.rs", 14); ("src/sqlite/private.rs", 14);
    ("src/runtime.rs", 11);
    ("src/runtime/remote_control.rs", 11);
    ("src/runtime/backfill.rs", 10);
    ("src/runtime/guardian_feedback.rs", 10);
    ("src/model/thread_goal.rs", 9);
    ("src/runtime/memory_versions.rs", 9);
    ("src/runtime/thread_sections.rs", 8);
    ("src/model/rollout_migration_state.rs", 6);
    ("src/runtime/model_ids.rs", 6);
    ("src/runtime/thread_read_state.rs", 6);
    ("src/model/backfill_state.rs", 5);
    ("src/runtime/rollout_migration.rs", 5);
    ("src/model/queued_item.rs", 4);
    ("src/runtime/memory_readiness.rs", 2);
    ("src/runtime/thread_metadata.rs", 1);
    ("src/sqlite/validation.rs", 1) ]

let operand_census =
  [ ("await", 339); ("method_call", 199); ("call", 94);
    ("ident", 10) ]

let continuation_census =
  [ ("semicolon", 426); ("comma", 89); ("chain", 47);
    ("close_paren", 39); ("open_brace", 22);
    ("close_brace", 9); ("else", 4); ("logic", 2);
    ("assign", 2); ("operator", 2) ]

let family_census =
  [ ("question_anyhow", 597); ("question_io", 45) ]

let callee_census =
  [ ("try_get", 108); ("regular_file_exists", 18);
    ("try_from", 17); ("context", 16); ("map_err", 15);
    ("transpose", 9) ]

let count_where pred xs =
  List.fold_left
    (fun acc x -> if pred x then acc + 1 else acc)
    0 xs

let entry_file (_, file, _, _, _, _, _, _, _) = file
let entry_keyword (_, _, _, _, _, _, keyword, _, _) = keyword
let entry_form (_, _, _, _, _, _, _, form, _) = form
let entry_text (_, _, _, _, _, _, _, _, text) = text

let operand_part entry =
  match String.split_on_char '/' (entry_form entry) with
  | operand :: _ -> operand
  | [] -> ""

let continuation_part entry =
  match String.split_on_char '/' (entry_form entry) with
  | _ :: continuation :: _ -> continuation
  | _ -> ""

let body_keys entries =
  List.sort_uniq compare
    (List.map
       (fun (crate, file, _, method_line, _, _, _, _, _) ->
         (crate, file, method_line))
       entries)

let checks =
  [ ( "registry total, bodies and keywords",
      List.length entries = cluster_census.qt_total
      && List.length (body_keys entries)
         = cluster_census.qt_bodies
      && List.for_all
           (fun e ->
             Surface.family_of_keyword (entry_keyword e) <> None)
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
          = (if crate = "state" then
               Body.count_of counts "question"
             else 0)
          && self_type <> "")
        all_bodies
      && List.for_all
           (fun (crate, file, _, method_line, self_type,
                 method_name, _, _, _) ->
             crate = "state"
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
      cluster_census.qt_primary_total
      - cluster_census.qt_macro_bodied
      - cluster_census.qt_loop_transfer_bodied
      - cluster_census.qt_effect_bodied
      - cluster_census.qt_match_bodied
      - cluster_census.qt_bodied
      = cluster_census.qt_primary_remaining
      && List.fold_left
           (fun acc (_, n) -> acc + n)
           0 remaining_by_lens
         = cluster_census.qt_primary_remaining
      && List.for_all
           (fun (name, _) -> Body.lens_is_primary name)
           remaining_by_lens );
    ( "question lens accounting per crate",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.qt_lens_total
      && List.for_all
           (fun (crate, n) ->
             List.fold_left
               (fun acc (crate', _, _, _, _, _, _, _, counts) ->
                 if crate' = crate then
                   acc + Body.count_of counts "question"
                 else acc)
               0 all_bodies
             = n)
           crate_census
      && List.fold_left
           (fun acc (_, _, _, _, _, _, _, _, counts) ->
             acc + Body.count_of counts "question")
           0 all_bodies
         = cluster_census.qt_lens_total );
    ( "per-file census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        file_census
      = cluster_census.qt_total
      && List.for_all
           (fun (file, n) ->
             count_where
               (fun e -> entry_file e = file)
               entries
             = n)
           file_census );
    ( "operand census and parser agreement",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        operand_census
      = cluster_census.qt_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> operand_part e = form)
               entries
             = n)
           operand_census
      && List.for_all
           (fun e ->
             Surface.operand_form_name
               (Surface.operand_form (entry_text e))
             = operand_part e)
           entries );
    ( "continuation census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        continuation_census
      = cluster_census.qt_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> continuation_part e = form)
               entries
             = n)
           continuation_census );
    ( "error family census and bodies",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        family_census
      = cluster_census.qt_total
      && List.for_all
           (fun (keyword, n) ->
             count_where
               (fun e -> entry_keyword e = keyword)
               entries
             = n)
           family_census
      && List.length
           (body_keys
              (List.filter
                 (fun e ->
                   entry_keyword e = "question_anyhow")
                 entries))
         = 155
      && List.length
           (body_keys
              (List.filter
                 (fun e -> entry_keyword e = "question_io")
                 entries))
         = 13 );
    ( "callee census",
      List.for_all
        (fun (name, n) ->
          count_where
            (fun e -> Surface.callee_name (entry_text e) = name)
            entries
          = n)
        callee_census );
    ( "sqlx chains and error-shaping wrappers",
      count_where
        (fun e -> Surface.is_sqlx_chain (entry_text e))
        entries
      = 154
      && count_where
           (fun e ->
             Surface.wrapper_of (entry_text e)
             = Surface.Wrap_context)
           entries
         = 16
      && count_where
           (fun e ->
             Surface.wrapper_of (entry_text e)
             = Surface.Wrap_map_err)
           entries
         = 15
      && count_where
           (fun e ->
             Surface.wrapper_of (entry_text e)
             = Surface.Wrap_transpose)
           entries
         = 9 );
    ( "busiest body and state body coverage",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if crate = "state" then
            max acc (Body.count_of counts "question")
          else acc)
        0 all_bodies
      = 38
      && count_where
           (fun (crate, _, _, _, _, _, _, _, _) ->
             crate = "state")
           all_bodies
         = 294
      && count_where
           (fun (_, _, _, _, self_type, name, _, _, _) ->
             self_type = "ThreadRow" && name = "try_from_row")
           entries
         = 38 );
    ( "no double question, let-else sites",
      List.for_all
        (fun e ->
          let text = entry_text e in
          Surface.ends_with "?" text
          && not (Surface.ends_with "??" text)
          && Surface.operand_form text <> Surface.Op_other)
        entries
      && count_where
           (fun e -> continuation_part e = "else")
           entries
         = 4 ) ]

let check_count = List.length checks
