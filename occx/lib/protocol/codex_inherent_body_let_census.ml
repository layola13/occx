(* Completeness round 43 (2026-12-25), protocol line:
   inherent-method body let census and registry
   agreement.  Method and semantics in
   codex_inherent_body_let_surface.ml.  Layer: one
   primary lens of the round-38 body occurrence census
   bodied in part -- the let lens's protocol and
   rollout cluster, 558 of 1,738 occurrences in 210
   inherent bodies (41 files; context let_statement
   408, let_else 56, if_let 79, let_chain 12,
   while_let 3; pattern ident 365, tuple_variant 124,
   tuple 31, struct_pattern 29, wildcard 9;
   initializer method_call 199, call 92, question 68,
   reference 40, ident 30, match 30, if 20, operator
   17, field 12, struct_literal 11, await 11, macro
   8, literal 11, closure 5, path 1, async_block 1,
   array 1, unary 1; continuation semicolon 464,
   body_brace 81, chain_and 12, fat_arrow 1).  The
   other 1,180 let occurrences stay registered by
   lens (state 628, app-server-protocol 264,
   utils/path-uri 108, history 85, prompts 48,
   utils/json-equality 17, utils/absolute-path 15,
   utils/model-facing-id 14, utils/output-truncation
   1).  With the macro (324), loop/transfer (659),
   effect (569), match (366) and state-question (642)
   clusters bodied, primary body occurrences
   remaining are 2,339 of 5,457: let 1,180, if 840,
   question 319.  The count is a raw occurrence sum
   across lenses, including already-bodied assert
   occurrences with no equivalent deduction; secondary
   overlapping lenses stay registered in the round-38
   census and are never added in.  ococ overlap
   registered only; nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_let_surface

let entries = Codex_inherent_body_let_registry.entries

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
  lt_bodied : int;
  lt_primary_remaining : int;
  lt_lens_total : int;
}

let cluster_census =
  { lt_total = 558;
    lt_bodies = 210;
    lt_primary_total = 5457;
    lt_macro_bodied = 324;
    lt_loop_transfer_bodied = 659;
    lt_effect_bodied = 569;
    lt_match_bodied = 366;
    lt_question_bodied = 642;
    lt_bodied = 558;
    lt_primary_remaining = 2339;
    lt_lens_total = 1738 }

(* Remaining primary lenses after the macro,
   loop/transfer, effect, match, state-question and
   protocol/rollout-let clusters, in round-38 lens
   order. *)
let remaining_by_lens =
  [ ("let", 1180); ("if", 840); ("question", 319) ]

(* Let occurrences per crate over the whole lens:
   protocol and rollout bodied this round, the rest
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

let file_census =
  [ ("protocol", "src/permissions.rs", 114);
    ("rollout", "src/recorder.rs", 99);
    ("protocol", "src/models/executed_tool_calls.rs", 42);
    ("protocol", "src/models.rs", 33);
    ("protocol", "src/protocol.rs", 25);
    ("protocol", "src/legacy_events.rs", 20);
    ("rollout", "src/rollout_reference_index.rs", 16);
    ("rollout", "src/writer_lock.rs", 16);
    ("rollout", "src/compression.rs", 15);
    ("rollout", "src/persistence_metrics.rs", 15);
    ("protocol", "src/permissions/enforcement.rs", 11);
    ("protocol", "src/permissions/local_aliases.rs", 11);
    ("protocol", "src/permissions/path_access.rs", 11);
    ("rollout", "src/image_fields.rs", 11);
    ("rollout", "src/rollout_file_name.rs", 11);
    ("protocol", "src/permissions/protected_targets.rs", 10);
    ("protocol", "src/budget_units.rs", 9);
    ("protocol", "src/permissions/target.rs", 9);
    ("protocol", "src/error.rs", 8);
    ("rollout", "src/reverse_jsonl_scanner.rs", 8);
    ("rollout", "src/list.rs", 6);
    ("protocol", "src/items.rs", 5);
    ("protocol", "src/openai_models.rs", 5);
    ("protocol", "src/permissions/deny_read_validator.rs", 5);
    ("protocol", "src/response_item_id.rs", 5);
    ("rollout", "src/compression/error_metrics.rs", 5);
    ("protocol", "src/approvals.rs", 4);
    ("protocol", "src/capabilities.rs", 3);
    ("protocol", "src/config_types.rs", 3);
    ("rollout", "src/image_envelope.rs", 3);
    ("rollout", "src/ordinal.rs", 3);
    ("rollout", "src/search/snippet_matcher.rs", 3);
    ("protocol", "src/hooks.rs", 2);
    ("protocol", "src/models/mcp_content.rs", 2);
    ("protocol", "src/request_country.rs", 2);
    ("rollout", "src/model_context.rs", 2);
    ("rollout", "src/seekable_reader.rs", 2);
    ("protocol", "src/environment.rs", 1);
    ("protocol", "src/openai_models/guardian.rs", 1);
    ("rollout", "src/compression/read_diagnostics.rs", 1);
    ("rollout", "src/images.rs", 1) ]

let keyword_census =
  [ ("let_statement", 408); ("if_let", 79);
    ("let_else", 56); ("let_chain", 12);
    ("while_let", 3) ]

let pattern_census =
  [ ("ident", 365); ("tuple_variant", 124);
    ("tuple", 31); ("struct_pattern", 29);
    ("wildcard", 9) ]

let init_census =
  [ ("method_call", 199); ("call", 92);
    ("question", 68); ("reference", 40);
    ("ident", 30); ("match", 30); ("if", 20);
    ("operator", 17); ("field", 12);
    ("struct_literal", 11); ("await", 11);
    ("macro", 8); ("literal", 11); ("closure", 5);
    ("path", 1); ("async_block", 1); ("array", 1);
    ("unary", 1) ]

let continuation_census =
  [ ("semicolon", 464); ("body_brace", 81);
    ("chain_and", 12); ("fat_arrow", 1) ]

let callee_census = [ ("new", 30); ("collect", 21) ]

let count_where pred xs =
  List.fold_left
    (fun acc x -> if pred x then acc + 1 else acc)
    0 xs

let entry_crate (crate, _, _, _, _, _, _, _, _) = crate
let entry_file (_, file, _, _, _, _, _, _, _) = file
let entry_keyword (_, _, _, _, _, _, keyword, _, _) = keyword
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

let in_cluster crate = crate = "protocol" || crate = "rollout"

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
      && count_where
           (fun e -> entry_crate e = "protocol")
           entries
         = 341
      && count_where
           (fun e -> entry_crate e = "rollout")
           entries
         = 217 );
    ( "per-file census",
      List.fold_left (fun acc (_, _, n) -> acc + n) 0
        file_census
      = cluster_census.lt_total
      && List.length file_census = 41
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
             Surface.pattern_form_name
               (Surface.pattern_form (entry_text e))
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
             Surface.init_form_name
               (Surface.init_form (entry_text e))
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
      = 79
      && count_where
           (fun e -> Surface.is_typed (entry_text e))
           entries
         = 22
      && count_where
           (fun e -> Surface.pattern_binds_mut (entry_text e))
           entries
         = 4
      && count_where
           (fun e -> Surface.pattern_has_rest (entry_text e))
           entries
         = 18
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
         = 51
      && count_where
           (fun e -> entry_keyword e = "let_else")
           entries
         = 56
      && List.for_all
           (fun e ->
             if entry_keyword e = "let_statement" then
               List.mem (form_part 0 e)
                 [ "ident"; "tuple"; "wildcard";
                   "struct_pattern" ]
             else
               List.mem (form_part 0 e)
                 [ "tuple_variant"; "struct_pattern" ])
           entries );
    ( "busiest body, heads, callees and else divergence",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if in_cluster crate then
            max acc (Body.count_of counts "let")
          else acc)
        0 all_bodies
      = 42
      && count_where
           (fun (_, _, _, _, self_type, name, _, _, _) ->
             self_type = "FileSystemSandboxPolicy"
             && name = "writable_roots")
           entries
         = 42
      && count_where
           (fun e ->
             Surface.pattern_head (entry_text e) = "Some")
           entries
         = 99
      && count_where
           (fun e ->
             Surface.pattern_head (entry_text e)
             = "Self::Create")
           entries
         = 13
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
             && Surface.contains_word "return"
                  (Surface.else_block_of (entry_text e)))
           entries
         = 47
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.contains_word "continue"
                  (Surface.else_block_of (entry_text e)))
           entries
         = 7
      && count_where
           (fun e ->
             entry_keyword e = "let_else"
             && Surface.contains_word "break"
                  (Surface.else_block_of (entry_text e)))
           entries
         = 2
      && List.for_all
           (fun e ->
             entry_keyword e <> "let_else"
             || Surface.else_diverges (entry_text e))
           entries ) ]

let check_count = List.length checks
