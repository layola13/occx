(* Completeness round 44 (2026-12-25), protocol line:
   inherent-method body let census and registry
   agreement, residual cluster.  Method and semantics
   in codex_inherent_body_let_residual_surface.ml.
   Layer: the let lens of the round-38 body
   occurrence census bodied further -- every
   remaining crate except state, 552 of 1,738
   occurrences in 174 inherent bodies (35 files;
   context let_statement 412, if_let 81, let_chain
   20, let_else 39, while_let 0; pattern ident 387,
   tuple_variant 118, tuple 23, struct_pattern 20,
   slice 3, wildcard 1; initializer method_call 220,
   call 92, question 63, ident 32, reference 27,
   match 24, if 22, struct_literal 19, operator 15,
   macro 8, closure 7, block 7, field 6, literal 6,
   tuple 3, array 1; continuation semicolon 451,
   body_brace 79, chain_and 22).  With round 43's
   protocol/rollout cluster (558) the let lens is
   bodied except state (628).  With the macro (324),
   loop/transfer (659), effect (569), match (366)
   and state-question (642) clusters bodied, primary
   body occurrences remaining are 1,787 of 5,457:
   let 628, if 840, question 319.  The count is a
   raw occurrence sum across lenses, including
   already-bodied assert occurrences with no
   equivalent deduction; secondary overlapping
   lenses stay registered in the round-38 census and
   are never added in.  ococ overlap registered
   only; nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_let_residual_surface

let entries =
  Codex_inherent_body_let_residual_registry.entries

let prior_entries = Codex_inherent_body_let_registry.entries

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
  { lt_total = 552;
    lt_bodies = 174;
    lt_primary_total = 5457;
    lt_macro_bodied = 324;
    lt_loop_transfer_bodied = 659;
    lt_effect_bodied = 569;
    lt_match_bodied = 366;
    lt_question_bodied = 642;
    lt_prior_bodied = 558;
    lt_bodied = 552;
    lt_primary_remaining = 1787;
    lt_lens_total = 1738 }

(* Remaining primary lenses after the macro,
   loop/transfer, effect, match, state-question and
   let (protocol/rollout and residual) clusters, in
   round-38 lens order. *)
let remaining_by_lens =
  [ ("let", 628); ("if", 840); ("question", 319) ]

(* Let occurrences per crate over the whole lens:
   protocol and rollout bodied in round 43, the
   eight residual crates bodied this round, state
   remaining. *)
let crate_census =
  [ ("state", 628); ("protocol", 341);
    ("app-server-protocol", 264); ("rollout", 217);
    ("utils/path-uri", 108); ("history", 85);
    ("prompts", 48); ("utils/json-equality", 17);
    ("utils/absolute-path", 15);
    ("utils/model-facing-id", 14);
    ("utils/output-truncation", 1); ("utils/string", 0);
    ("utils/redacted-string", 0) ]

let cluster_crate_census =
  [ ("app-server-protocol", 264);
    ("utils/path-uri", 108); ("history", 85);
    ("prompts", 48); ("utils/json-equality", 17);
    ("utils/absolute-path", 15);
    ("utils/model-facing-id", 14);
    ("utils/output-truncation", 1) ]

let file_census =
  [ ("app-server-protocol", "src/protocol/thread_history.rs", 180);
    ("utils/path-uri", "src/lib.rs", 67);
    ("history", "src/retained_context.rs", 33);
    ("prompts", "src/permissions_instructions.rs", 30);
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 30);
    ("history", "src/reconciled_retained_context.rs", 17);
    ("utils/json-equality", "src/lib.rs", 17);
    ("utils/path-uri", "src/api_path_string.rs", 15);
    ("history", "src/lib.rs", 14);
    ("utils/path-uri", "src/config_path.rs", 13);
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 13);
    ("utils/absolute-path", "src/lib.rs", 12);
    ("utils/model-facing-id", "src/lib.rs", 10);
    ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 10);
    ("app-server-protocol", "src/protocol/item_builders.rs", 9);
    ("history", "src/retained_assistant_messages.rs", 8);
    ("app-server-protocol", "src/protocol/turn_items_view.rs", 8);
    ("history", "src/heartbeat.rs", 7);
    ("prompts", "src/model_messages.rs", 7);
    ("utils/path-uri", "src/native_path_bytes.rs", 6);
    ("prompts", "src/model_messages/plugins.rs", 5);
    ("utils/path-uri", "src/registered_path.rs", 5);
    ("prompts", "src/model_messages/multi_agent.rs", 4);
    ("utils/model-facing-id", "src/bindings.rs", 4);
    ("app-server-protocol", "src/protocol/v2/item.rs", 4);
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 4);
    ("history", "src/initial_context_ids.rs", 3);
    ("history", "src/retained_source.rs", 3);
    ("utils/absolute-path", "src/system_aliases.rs", 3);
    ("app-server-protocol", "src/protocol/common.rs", 3);
    ("app-server-protocol", "src/protocol/v2/realtime.rs", 3);
    ("utils/path-uri", "src/environment_path_uri.rs", 2);
    ("prompts", "src/model_messages/apps.rs", 1);
    ("prompts", "src/model_messages/incremental_tools.rs", 1);
    ("utils/output-truncation", "src/lib.rs", 1) ]

let keyword_census =
  [ ("let_statement", 412); ("if_let", 81);
    ("let_else", 39); ("let_chain", 20);
    ("while_let", 0) ]

let pattern_census =
  [ ("ident", 387); ("tuple_variant", 118);
    ("tuple", 23); ("struct_pattern", 20);
    ("slice", 3); ("wildcard", 1) ]

let init_census =
  [ ("method_call", 220); ("call", 92);
    ("question", 63); ("ident", 32);
    ("reference", 27); ("match", 24); ("if", 22);
    ("struct_literal", 19); ("operator", 15);
    ("macro", 8); ("closure", 7); ("block", 7);
    ("field", 6); ("literal", 6); ("tuple", 3);
    ("array", 1) ]

let continuation_census =
  [ ("semicolon", 451); ("body_brace", 79);
    ("chain_and", 22) ]

let callee_census =
  [ ("and_then", 16); ("collect", 12); ("new", 11);
    ("unwrap_or", 10) ]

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
  List.mem crate
    [ "app-server-protocol"; "utils/path-uri";
      "history"; "prompts"; "utils/json-equality";
      "utils/absolute-path"; "utils/model-facing-id";
      "utils/output-truncation" ]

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
    ( "let lens accounting per crate",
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
      && List.length prior_entries
         = cluster_census.lt_prior_bodied
      && cluster_census.lt_prior_bodied
         + cluster_census.lt_bodied + 628
         = cluster_census.lt_lens_total );
    ( "per-file census",
      List.fold_left (fun acc (_, _, n) -> acc + n) 0
        file_census
      = cluster_census.lt_total
      && List.length file_census = 35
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
      = 58
      && count_where
           (fun e -> Surface.is_typed (entry_text e))
           entries
         = 7
      && count_where
           (fun e ->
             Surface.pattern_binds_mut (entry_text e))
           entries
         = 3
      && count_where
           (fun e ->
             Surface.pattern_has_rest (entry_text e))
           entries
         = 17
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
         = 24
      && count_where
           (fun e -> entry_keyword e = "let_else")
           entries
         = 39
      && List.for_all
           (fun e ->
             if entry_keyword e = "let_statement" then
               List.mem (form_part 0 e)
                 [ "ident"; "tuple"; "wildcard";
                   "tuple_variant"; "struct_pattern" ]
             else
               List.mem (form_part 0 e)
                 [ "tuple_variant"; "struct_pattern";
                   "slice"; "tuple" ])
           entries );
    ( "busiest body, heads, callees and else divergence",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if in_cluster crate then
            max acc (Body.count_of counts "let")
          else acc)
        0 all_bodies
      = 18
      && count_where
           (fun (_, _, _, _, self_type, name, _, _, _) ->
             self_type = "ThreadHistoryBuilder"
             && name = "build_user_inputs")
           entries
         = 18
      && count_where
           (fun e ->
             Surface.pattern_head (entry_text e) = "Some")
           entries
         = 105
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
         = 30
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.else_divergence_name (entry_text e)
                = "continue")
           entries
         = 5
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
                = "unreachable")
           entries
         = 3
      && List.for_all
           (fun e ->
             entry_keyword e <> "let_else"
             || Surface.else_diverges (entry_text e))
           entries ) ]

let check_count = List.length checks
