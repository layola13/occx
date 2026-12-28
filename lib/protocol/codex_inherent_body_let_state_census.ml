(* Completeness round 45 (2026-12-25), protocol line:
   inherent-method body let census and registry
   agreement, state cluster.  Method and semantics
   in codex_inherent_body_let_state_surface.ml.
   Layer: the let lens of the round-38 body
   occurrence census bodied whole -- state, the
   last let cluster, 628 of 1,738 occurrences in
   157 inherent bodies (34 files; context
   let_statement 550, if_let 51, let_else 22,
   let_chain 5, while_let 0; pattern ident 537,
   tuple_variant 76, tuple 9, struct_pattern 3,
   wildcard 2, path 1; initializer question 254,
   method_call 163, call 86, ident 41, await 21,
   match 20, if 10, literal 7, reference 6,
   unsafe_block 4, struct_literal 3, operator 3,
   async_block 2, block 2, field 2, closure 2,
   array 1, macro 1; continuation semicolon 572,
   body_brace 46, chain_and 10).  With round 43's
   protocol/rollout cluster (558) and round 44's
   residual cluster (552) the let lens is complete.
   With the macro (324), loop/transfer (659),
   effect (569), match (366) and state-question
   (642) clusters bodied, primary body occurrences
   remaining are 1,159 of 5,457: if 840, question
   319.  The count is a raw occurrence sum across
   lenses, including already-bodied assert
   occurrences with no equivalent deduction;
   secondary overlapping lenses stay registered in
   the round-38 census and are never added in.
   ococ overlap registered only; nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_let_state_surface

let entries =
  Codex_inherent_body_let_state_registry.entries

let prior_entries = Codex_inherent_body_let_registry.entries

let residual_entries =
  Codex_inherent_body_let_residual_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  lt_total : int;
  lt_bodies : int;
  lt_primary_total : int;
  lt_macro_bodied : int;
  lt_loop_transfer_bodied : int;
  lt_effect_bodied : int;
  lt_match_bodied : int;
  lt_question_bodied : int;
  lt_prior_bodied : int;
  lt_bodied : int;
  lt_primary_remaining : int;
  lt_lens_total : int;
}

let cluster_census =
  { lt_total = 628;
    lt_bodies = 157;
    lt_primary_total = 5457;
    lt_macro_bodied = 324;
    lt_loop_transfer_bodied = 659;
    lt_effect_bodied = 569;
    lt_match_bodied = 366;
    lt_question_bodied = 642;
    lt_prior_bodied = 1110;
    lt_bodied = 628;
    lt_primary_remaining = 1159;
    lt_lens_total = 1738 }

(* Remaining primary lenses after the macro,
   loop/transfer, effect, match, state-question and
   let (protocol/rollout, residual and state)
   clusters, in round-38 lens order. *)
let remaining_by_lens = [ ("if", 840); ("question", 319) ]

(* Let occurrences per crate over the whole lens:
   protocol and rollout bodied in round 43, the
   eight residual crates in round 44, state this
   round; the lens is complete. *)
let crate_census =
  [ ("state", 628); ("protocol", 341);
    ("app-server-protocol", 264); ("rollout", 217);
    ("utils/path-uri", 108); ("history", 85);
    ("prompts", 48); ("utils/json-equality", 17);
    ("utils/absolute-path", 15);
    ("utils/model-facing-id", 14);
    ("utils/output-truncation", 1); ("utils/string", 0);
    ("utils/redacted-string", 0) ]

let cluster_crate_census = [ ("state", 628) ]

let file_census =
  [ ("state", "src/runtime/memories.rs", 112);
    ("state", "src/runtime/threads.rs", 72);
    ("state", "src/runtime/projects.rs", 52);
    ("state", "src/runtime/logs.rs", 39);
    ("state", "src/nfs_migration.rs", 38);
    ("state", "src/runtime.rs", 37);
    ("state", "src/runtime/thread_attachments.rs", 36);
    ("state", "src/sqlite.rs", 32);
    ("state", "src/runtime/goals.rs", 31);
    ("state", "src/sqlite/rollout_images.rs", 22);
    ("state", "src/runtime/thread_section_order.rs", 20);
    ("state", "src/nfs_migration/replacement.rs", 19);
    ("state", "src/runtime/queued_items.rs", 18);
    ("state", "src/sqlite/private.rs", 13);
    ("state", "src/runtime/external_agent_config_imports.rs", 9);
    ("state", "src/runtime/logs_maintenance.rs", 9);
    ("state", "src/log_db.rs", 8);
    ("state", "src/runtime/reclamation.rs", 8);
    ("state", "src/runtime/thread_read_state.rs", 6);
    ("state", "src/runtime/thread_sections.rs", 6);
    ("state", "src/runtime/backfill.rs", 5);
    ("state", "src/runtime/model_ids.rs", 5);
    ("state", "src/runtime/rollout_migration.rs", 5);
    ("state", "src/runtime/thread_metadata.rs", 5);
    ("state", "src/model/thread_metadata_builder.rs", 4);
    ("state", "src/runtime/remote_control.rs", 4);
    ("state", "src/model/rollout_migration_state.rs", 3);
    ("state", "src/model/thread_metadata.rs", 3);
    ("state", "src/model/backfill_state.rs", 2);
    ("state", "src/model/log.rs", 1);
    ("state", "src/runtime/guardian_feedback.rs", 1);
    ("state", "src/runtime/memory_readiness.rs", 1);
    ("state", "src/runtime/memory_versions.rs", 1);
    ("state", "src/sqlite/validation.rs", 1) ]

let keyword_census =
  [ ("let_statement", 550); ("if_let", 51);
    ("let_else", 22); ("let_chain", 5);
    ("while_let", 0) ]

let pattern_census =
  [ ("ident", 537); ("tuple_variant", 76);
    ("tuple", 9); ("struct_pattern", 3);
    ("wildcard", 2); ("path", 1) ]

let init_census =
  [ ("question", 254); ("method_call", 163);
    ("call", 86); ("ident", 41); ("await", 21);
    ("match", 20); ("if", 10); ("literal", 7);
    ("reference", 6); ("unsafe_block", 4);
    ("struct_literal", 3); ("operator", 3);
    ("async_block", 2); ("block", 2); ("field", 2);
    ("closure", 2); ("array", 1); ("macro", 1) ]

let continuation_census =
  [ ("semicolon", 572); ("body_brace", 46);
    ("chain_and", 10) ]

let callee_census =
  [ ("new", 36); ("to_string", 22);
    ("timestamp", 18); ("rows_affected", 13) ]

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

let in_cluster crate = crate = "state"

let checks =
  [ ( "registry total, bodies and keywords",
      List.length entries = cluster_census.lt_total
      && List.length (body_keys entries)
         = cluster_census.lt_bodies
      && List.for_all
           (fun e ->
             Surface.context_of_keyword (entry_keyword e)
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
               Body.count_of counts "let"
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
      cluster_census.lt_primary_total
      - cluster_census.lt_macro_bodied
      - cluster_census.lt_loop_transfer_bodied
      - cluster_census.lt_effect_bodied
      - cluster_census.lt_match_bodied
      - cluster_census.lt_question_bodied
      - cluster_census.lt_prior_bodied
      - cluster_census.lt_bodied
      = cluster_census.lt_primary_remaining
      && List.fold_left
           (fun acc (_, n) -> acc + n)
           0 remaining_by_lens
         = cluster_census.lt_primary_remaining
      && List.for_all
           (fun (name, _) -> Body.lens_is_primary name)
           remaining_by_lens );
    ( "let lens accounting per crate, lens complete",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.lt_lens_total
      && List.for_all
           (fun (crate, n) ->
             List.fold_left
               (fun acc (crate', _, _, _, _, _, _, _, counts) ->
                 if crate' = crate then
                   acc + Body.count_of counts "let"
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
      && List.length prior_entries = 558
      && List.length residual_entries = 552
      && cluster_census.lt_prior_bodied
         = List.length prior_entries
           + List.length residual_entries
      && cluster_census.lt_prior_bodied
         + cluster_census.lt_bodied
         = cluster_census.lt_lens_total );
    ( "per-file census",
      List.fold_left (fun acc (_, _, n) -> acc + n) 0
        file_census
      = cluster_census.lt_total
      && List.length file_census = 34
      && List.for_all
           (fun (crate, file, n) ->
             count_where
               (fun e ->
                 entry_crate e = crate
                 && entry_file e = file)
               entries
             = n)
           file_census );
    ( "keyword census and context bodies",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        keyword_census
      = cluster_census.lt_total
      && List.for_all
           (fun (keyword, n) ->
             count_where
               (fun e -> entry_keyword e = keyword)
               entries
             = n)
           keyword_census
      && List.for_all
           (fun e ->
             (entry_keyword e = "let_else")
             = Surface.has_else (entry_text e))
           entries );
    ( "pattern census and parser agreement",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        pattern_census
      = cluster_census.lt_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> form_part 0 e = form)
               entries
             = n)
           pattern_census
      && List.for_all
           (fun e ->
             Surface.pattern_form_name (entry_text e)
             = form_part 0 e)
           entries );
    ( "initializer census and parser agreement",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        init_census
      = cluster_census.lt_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> form_part 1 e = form)
               entries
             = n)
           init_census
      && List.for_all
           (fun e ->
             Surface.init_form_name (entry_text e)
             = form_part 1 e)
           entries );
    ( "continuation census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        continuation_census
      = cluster_census.lt_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> form_part 2 e = form)
               entries
             = n)
           continuation_census
      && List.for_all
           (fun e ->
             (form_part 2 e = "semicolon")
             = Surface.ends_with ";" (entry_text e))
           entries );
    ( "mut, typed, inner mut and rest",
      count_where
        (fun e -> Surface.is_mut (entry_text e))
        entries
      = 108
      && count_where
           (fun e -> Surface.is_typed (entry_text e))
           entries
         = 42
      && count_where
           (fun e ->
             Surface.pattern_binds_mut (entry_text e))
           entries
         = 3
      && count_where
           (fun e ->
             Surface.pattern_has_rest (entry_text e))
           entries
         = 0
      && List.for_all
           (fun e ->
             (not (Surface.is_mut (entry_text e)))
             || entry_keyword e = "let_statement")
           entries
      && List.for_all
           (fun e ->
             (not (Surface.is_typed (entry_text e)))
             || entry_keyword e = "let_statement")
           entries );
    ( "secondary lens agreement, let-else exact",
      List.for_all
        (fun (crate, file, line, _, name, _, _, _, counts) ->
          (not (in_cluster crate))
          || (count_where
                (fun (crate', file', _, method_line, _,
                      method_name, keyword, _, _) ->
                  crate' = crate && file' = file
                  && method_line = line && method_name = name
                  && keyword = "if_let")
                entries
              = Body.count_of counts "if_let"
              && count_where
                   (fun (crate', file', _, method_line, _,
                         method_name, keyword, _, _) ->
                     crate' = crate && file' = file
                     && method_line = line
                     && method_name = name
                     && keyword = "while_let")
                   entries
                 = Body.count_of counts "while_let"
              && count_where
                   (fun (crate', file', _, method_line, _,
                         method_name, _, _, text) ->
                     crate' = crate && file' = file
                     && method_line = line
                     && method_name = name
                     && Surface.is_mut text)
                   entries
                 = Body.count_of counts "let_mut"
              && count_where
                   (fun (crate', file', _, method_line, _,
                         method_name, keyword, _, _) ->
                     crate' = crate && file' = file
                     && method_line = line
                     && method_name = name
                     && keyword = "let_else")
                   entries
                 >= Body.count_of counts "let_else"))
        all_bodies
      && List.fold_left
           (fun acc (crate, _, _, _, _, _, _, _, counts) ->
             if in_cluster crate then
               acc + Body.count_of counts "let_else"
             else acc)
           0 all_bodies
         = 21
      && count_where
           (fun e -> entry_keyword e = "let_else")
           entries
         = 22
      && List.for_all
           (fun e ->
             if entry_keyword e = "let_statement" then
               List.mem (form_part 0 e)
                 [ "ident"; "tuple"; "wildcard";
                   "struct_pattern" ]
             else
               List.mem (form_part 0 e)
                 [ "tuple_variant"; "struct_pattern";
                   "path" ])
           entries );
    ( "busiest body, heads, callees and else divergence",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if in_cluster crate then
            max acc (Body.count_of counts "let")
          else acc)
        0 all_bodies
      = 26
      && count_where
           (fun (_, _, _, _, self_type, name, _, _, _) ->
             self_type = "StateRuntime"
             && name = "init_inner")
           entries
         = 26
      && count_where
           (fun e ->
             Surface.pattern_head (entry_text e) = "Some")
           entries
         = 61
      && count_where
           (fun e ->
             Surface.pattern_head (entry_text e) = "Err")
           entries
         = 12
      && count_where
           (fun e ->
             Surface.pattern_head (entry_text e) = "Ok")
           entries
         = 3
      && List.for_all
           (fun (name, n) ->
             count_where
               (fun e ->
                 (form_part 1 e = "call"
                  || form_part 1 e = "method_call")
                 && Surface.callee_name (entry_text e) = name)
               entries
             = n)
           callee_census
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.else_divergence_name (entry_text e)
                = "return")
           entries
         = 17
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.else_divergence_name (entry_text e)
                = "bail")
           entries
         = 2
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.else_divergence_name (entry_text e)
                = "break")
           entries
         = 1
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.else_divergence_name (entry_text e)
                = "continue")
           entries
         = 1
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.else_divergence_name (entry_text e)
                = "unreachable")
           entries
         = 1
      && List.for_all
           (fun e ->
             entry_keyword e <> "let_else"
             || Surface.else_diverges (entry_text e))
           entries ) ]

let check_count = List.length checks
