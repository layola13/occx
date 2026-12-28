(* Completeness round 47 (2026-12-25), protocol line:
   inherent-method body if census and registry
   agreement, residual cluster.  Method and
   semantics in
   codex_inherent_body_if_residual_surface.ml.
   Layer: the if lens of the round-38 body
   occurrence census bodied whole -- round 46's
   core cluster (569) plus this residual cluster,
   271 occurrences in 128 inherent bodies (30
   files; keyword if 238, else_if 14, match_guard
   13, matches_guard 6; condition let 71, logic
   47, method_call 44, comparison 41, path 20,
   let_chain 18, negation 17, macro 7, field 3,
   call 2, deref 1; branch no_else 194, else_block
   44, else_if 14, guard_arm 13, guard_macro 6).
   With the macro (324), loop/transfer (659),
   effect (569), match (366), question (961, its
   residual cluster bodied in the same round) and
   let (1,738) clusters bodied, primary body
   occurrences remaining are 0 of 5,457.  The
   count is a raw occurrence sum across lenses,
   including already-bodied assert occurrences
   with no equivalent deduction; secondary
   overlapping lenses stay registered in the
   round-38 census and are never added in, though
   the else and if_let lenses close exactly over
   this cluster as the checks below show.  ococ
   overlap registered only; nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_if_residual_surface
module Core = Codex_inherent_body_if_surface

let entries = Codex_inherent_body_if_residual_registry.entries

let core_entries = Codex_inherent_body_if_registry.entries

let let_residual_entries =
  Codex_inherent_body_let_residual_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  ir_total : int;
  ir_bodies : int;
  ir_primary_total : int;
  ir_macro_bodied : int;
  ir_loop_transfer_bodied : int;
  ir_effect_bodied : int;
  ir_match_bodied : int;
  ir_question_bodied : int;
  ir_let_bodied : int;
  ir_if_bodied : int;
  ir_primary_remaining : int;
  ir_lens_total : int;
  ir_core_bodied : int;
}

let cluster_census =
  { ir_total = 271;
    ir_bodies = 128;
    ir_primary_total = 5457;
    ir_macro_bodied = 324;
    ir_loop_transfer_bodied = 659;
    ir_effect_bodied = 569;
    ir_match_bodied = 366;
    ir_question_bodied = 961;
    ir_let_bodied = 1738;
    ir_if_bodied = 840;
    ir_primary_remaining = 0;
    ir_lens_total = 840;
    ir_core_bodied = 569 }

(* No primary lens remains after this round: the
   residual if cluster and the residual question
   cluster body the last 590 occurrences. *)
let remaining_by_lens = []

(* If occurrences per crate over the whole lens:
   protocol, rollout and state bodied in round 46,
   the rest here. *)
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
  [ ("app-server-protocol", 118);
    ("utils/path-uri", 80); ("history", 44);
    ("prompts", 13); ("utils/absolute-path", 8);
    ("utils/json-equality", 4);
    ("utils/model-facing-id", 4) ]

let file_census =
  [
  ("app-server-protocol", "src/protocol/thread_history.rs", 76);
  ("utils/path-uri", "src/lib.rs", 49);
  ("app-server-protocol", "src/protocol/live_thread_projection.rs", 22);
  ("history", "src/retained_context.rs", 21);
  ("prompts", "src/permissions_instructions.rs", 11);
  ("utils/path-uri", "src/api_path_string.rs", 10);
  ("utils/path-uri", "src/config_path.rs", 10);
  ("history", "src/lib.rs", 8);
  ("utils/absolute-path", "src/lib.rs", 6);
  ("utils/path-uri", "src/native_path_bytes.rs", 6);
  ("history", "src/reconciled_retained_context.rs", 5);
  ("history", "src/retained_assistant_messages.rs", 5);
  ("app-server-protocol", "src/protocol/item_builders.rs", 4);
  ("app-server-protocol", "src/protocol/v2/permissions.rs", 4);
  ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 4);
  ("history", "src/heartbeat.rs", 4);
  ("utils/json-equality", "src/lib.rs", 4);
  ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 3);
  ("utils/model-facing-id", "src/lib.rs", 3);
  ("utils/path-uri", "src/platform.rs", 3);
  ("app-server-protocol", "src/protocol/turn_items_view.rs", 2);
  ("app-server-protocol", "src/protocol/v2/item.rs", 2);
  ("utils/absolute-path", "src/system_aliases.rs", 2);
  ("app-server-protocol", "src/protocol/v2/config.rs", 1);
  ("history", "src/initial_context_ids.rs", 1);
  ("prompts", "src/model_messages.rs", 1);
  ("prompts", "src/model_messages/multi_agent.rs", 1);
  ("utils/model-facing-id", "src/bindings.rs", 1);
  ("utils/path-uri", "src/environment_path_uri.rs", 1);
  ("utils/path-uri", "src/registered_path.rs", 1) ]

let keyword_census =
  [ ("if", 238); ("else_if", 14); ("match_guard", 13);
    ("matches_guard", 6) ]

let condition_census =
  [ ("let", 71); ("logic", 47); ("method_call", 44);
    ("comparison", 41); ("path", 20);
    ("let_chain", 18); ("negation", 17); ("macro", 7);
    ("field", 3); ("call", 2); ("deref", 1) ]

let branch_census =
  [ ("no_else", 194); ("else_block", 44);
    ("else_if", 14); ("guard_arm", 13);
    ("guard_macro", 6) ]

let callee_census =
  [ ("is_empty", 12); ("is_some", 11); ("any", 5) ]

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

let in_core crate =
  crate = "protocol" || crate = "rollout"
  || crate = "state"

let checks =
  [ ( "registry total, bodies and keywords",
      List.length entries = cluster_census.ir_total
      && List.length (body_keys entries)
         = cluster_census.ir_bodies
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
          = (if in_core crate then 0
             else Body.count_of counts "if")
          && count_where
               (fun (crate', file', _, method_line, _,
                     method_name, _, _, _) ->
                 crate' = crate && file' = file
                 && method_line = line && method_name = name)
               core_entries
             = (if in_core crate then
                  Body.count_of counts "if"
                else 0)
          && self_type <> "")
        all_bodies
      && List.for_all
           (fun (crate, file, _, method_line, self_type,
                 method_name, _, _, _) ->
             (not (in_core crate))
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
      cluster_census.ir_primary_total
      - cluster_census.ir_macro_bodied
      - cluster_census.ir_loop_transfer_bodied
      - cluster_census.ir_effect_bodied
      - cluster_census.ir_match_bodied
      - cluster_census.ir_question_bodied
      - cluster_census.ir_let_bodied
      - cluster_census.ir_if_bodied
      = cluster_census.ir_primary_remaining
      && remaining_by_lens = []
      && cluster_census.ir_core_bodied
         + cluster_census.ir_total
         = cluster_census.ir_lens_total
      && List.length core_entries
         + List.length entries
         = cluster_census.ir_lens_total );
    ( "if lens accounting per crate",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.ir_lens_total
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
           cluster_crate_census );
    ( "per-file census",
      List.fold_left (fun acc (_, _, n) -> acc + n) 0
        file_census
      = cluster_census.ir_total
      && List.length file_census = 30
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
      = cluster_census.ir_total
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
      = cluster_census.ir_total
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
           entries
      && count_where
           (fun e ->
             Core.condition_form_name (entry_text e)
             = "other")
           entries
         = 1 );
    ( "branch census and else lens closure",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        branch_census
      = cluster_census.ir_total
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
             if in_core crate then acc
             else acc + Body.count_of counts "else")
           0 all_bodies
         = 97
      && count_where
           (fun e -> form_part 1 e = "else_block")
           entries
         + count_where
             (fun e -> form_part 1 e = "else_if")
             entries
         + count_where
             (fun (_, _, _, _, _, _, keyword, _, _) ->
               keyword = "let_else")
             let_residual_entries
         = 97
      && List.fold_left
           (fun acc (_, _, _, _, _, _, _, _, counts) ->
             acc + Body.count_of counts "else")
           0 all_bodies
         = 258 );
    ( "if-let secondary lens and let segments",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if in_core crate then acc
          else acc + Body.count_of counts "if_let")
        0 all_bodies
      = 81
      && count_where
           (fun e -> Surface.opens_with_let (entry_text e))
           entries
         = 81
      && count_where
           (fun e ->
             Surface.let_segment_count (entry_text e) > 0)
           entries
         = 89
      && count_where
           (fun e ->
             Surface.let_segment_count (entry_text e) > 0
             && not (Surface.opens_with_let (entry_text e)))
           entries
         = 8
      && List.for_all
           (fun (crate, file, line, _, name, _, _, _, counts) ->
             in_core crate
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
      = 7
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.chain_length (entry_text e) = 3)
           entries
         = 7
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.chain_length (entry_text e) = 4)
           entries
         = 3
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.chain_length (entry_text e) = 5)
           entries
         = 1
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.let_segment_count (entry_text e)
                = 1)
           entries
         = 11
      && count_where
           (fun e ->
             form_part 0 e = "let_chain"
             && Surface.let_segment_count (entry_text e)
                = 4)
           entries
         = 1 );
    ( "guard and macro shapes",
      count_where
        (fun e ->
          entry_keyword e = "match_guard"
          || entry_keyword e = "matches_guard")
        entries
      = 19
      && count_where
           (fun e ->
             form_part 0 e = "macro"
             && Surface.macro_name_of (entry_text e)
                = "matches")
           entries
         = 4
      && count_where
           (fun e ->
             form_part 0 e = "macro"
             && Surface.macro_name_of (entry_text e) = "cfg")
           entries
         = 3
      && count_where
           (fun e ->
             form_part 0 e = "negation"
             && Surface.contains_word "matches"
                  (entry_text e))
           entries
         = 1
      && count_where
           (fun e -> Surface.is_deref_condition (entry_text e))
           entries
         = 1 );
    ( "busiest body, callees, await and question",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if in_core crate then acc
          else max acc (Body.count_of counts "if"))
        0 all_bodies
      = 12
      && count_where
           (fun (_, _, _, _, self_type, name, _, _, _) ->
             self_type = "PathUri" && name = "join")
           entries
         = 12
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
         = 0
      && count_where
           (fun e ->
             Surface.contains_word "matches" (entry_text e))
           entries
         = 14 ) ]

let check_count = List.length checks
