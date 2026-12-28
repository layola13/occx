(* Completeness round 47 (2026-12-25), protocol line:
   inherent-method body question census and
   registry agreement, residual cluster.  Method
   and semantics in
   codex_inherent_body_question_residual_surface.ml.
   Layer: the question lens of the round-38 body
   occurrence census bodied whole -- round 42's
   state cluster (642) plus this residual cluster,
   319 occurrences in 155 inherent bodies (52
   files; operand method_call 209, call 63, await
   24, field 16, ident 2, double 2, reference 1,
   match_block 1, macro_fragment 1; continuation
   semicolon 171, chain 75, comma 24, close_paren
   20, close_brace 12, open_brace 10, else 2,
   question 2, comparison 2, operator 1; error
   family option 156, io 104, custom Result 52,
   serde_json 6, macro repetition 1).  With the
   macro (324), loop/transfer (659), effect (569),
   match (366), let (1,738) and if (840, its
   residual cluster bodied in the same round)
   clusters bodied, primary body occurrences
   remaining are 0 of 5,457.  The count is a raw
   occurrence sum across lenses, including
   already-bodied assert occurrences with no
   equivalent deduction; secondary overlapping
   lenses stay registered in the round-38 census
   and are never added in.  ococ overlap
   registered only; nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_question_residual_surface
module Core = Codex_inherent_body_question_surface

let entries =
  Codex_inherent_body_question_residual_registry.entries

let state_entries = Codex_inherent_body_question_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  qr_total : int;
  qr_bodies : int;
  qr_primary_total : int;
  qr_macro_bodied : int;
  qr_loop_transfer_bodied : int;
  qr_effect_bodied : int;
  qr_match_bodied : int;
  qr_let_bodied : int;
  qr_if_bodied : int;
  qr_question_bodied : int;
  qr_primary_remaining : int;
  qr_lens_total : int;
  qr_state_bodied : int;
}

let cluster_census =
  { qr_total = 319;
    qr_bodies = 155;
    qr_primary_total = 5457;
    qr_macro_bodied = 324;
    qr_loop_transfer_bodied = 659;
    qr_effect_bodied = 569;
    qr_match_bodied = 366;
    qr_let_bodied = 1738;
    qr_if_bodied = 840;
    qr_question_bodied = 961;
    qr_primary_remaining = 0;
    qr_lens_total = 961;
    qr_state_bodied = 642 }

(* No primary lens remains after this round: the
   residual question cluster and the residual if
   cluster body the last 590 occurrences. *)
let remaining_by_lens = []

(* Question occurrences per crate over the whole
   lens: state bodied in round 42, the rest here. *)
let crate_census =
  [ ("state", 642); ("rollout", 94);
    ("utils/path-uri", 62); ("protocol", 53);
    ("prompts", 33); ("utils/json-equality", 33);
    ("history", 22); ("app-server-protocol", 13);
    ("utils/absolute-path", 5);
    ("utils/model-facing-id", 4);
    ("utils/output-truncation", 0);
    ("utils/string", 0); ("utils/redacted-string", 0) ]

let cluster_crate_census =
  [ ("rollout", 94); ("utils/path-uri", 62);
    ("protocol", 53); ("prompts", 33);
    ("utils/json-equality", 33); ("history", 22);
    ("app-server-protocol", 13);
    ("utils/absolute-path", 5);
    ("utils/model-facing-id", 4) ]

let file_census =
  [
  ("rollout", "src/recorder.rs", 42);
  ("utils/json-equality", "src/lib.rs", 33);
  ("prompts", "src/model_messages.rs", 32);
  ("utils/path-uri", "src/lib.rs", 27);
  ("utils/path-uri", "src/config_path.rs", 16);
  ("history", "src/lib.rs", 11);
  ("protocol", "src/permissions/local_aliases.rs", 11);
  ("rollout", "src/writer_lock.rs", 11);
  ("rollout", "src/rollout_file_name.rs", 10);
  ("utils/path-uri", "src/api_path_string.rs", 9);
  ("protocol", "src/permissions.rs", 8);
  ("rollout", "src/list.rs", 8);
  ("utils/path-uri", "src/registered_path.rs", 8);
  ("protocol", "src/permissions/protected_targets.rs", 6);
  ("rollout", "src/compression.rs", 5);
  ("rollout", "src/reverse_jsonl_scanner.rs", 5);
  ("rollout", "src/search/snippet_matcher.rs", 5);
  ("app-server-protocol", "src/protocol/live_thread_projection.rs", 4);
  ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 4);
  ("history", "src/heartbeat.rs", 4);
  ("app-server-protocol", "src/protocol/v2/permissions.rs", 3);
  ("history", "src/retained_source.rs", 3);
  ("protocol", "src/agent_path.rs", 3);
  ("protocol", "src/mcp.rs", 3);
  ("protocol", "src/models/mcp_content.rs", 3);
  ("protocol", "src/permissions/target.rs", 3);
  ("utils/absolute-path", "src/lib.rs", 3);
  ("utils/model-facing-id", "src/bindings.rs", 3);
  ("app-server-protocol", "src/protocol/common.rs", 2);
  ("history", "src/initial_context_ids.rs", 2);
  ("history", "src/retained_context.rs", 2);
  ("protocol", "src/error.rs", 2);
  ("protocol", "src/legacy_events.rs", 2);
  ("protocol", "src/models.rs", 2);
  ("protocol", "src/models/executed_tool_calls.rs", 2);
  ("protocol", "src/permissions/path_access.rs", 2);
  ("rollout", "src/image_envelope.rs", 2);
  ("rollout", "src/images.rs", 2);
  ("rollout", "src/rollout_reference_index.rs", 2);
  ("utils/absolute-path", "src/system_aliases.rs", 2);
  ("prompts", "src/model_messages/plugins.rs", 1);
  ("protocol", "src/permissions/deny_read_validator.rs", 1);
  ("protocol", "src/permissions/enforcement.rs", 1);
  ("protocol", "src/protocol.rs", 1);
  ("protocol", "src/response_item_id.rs", 1);
  ("protocol", "src/session_id.rs", 1);
  ("protocol", "src/thread_id.rs", 1);
  ("rollout", "src/compression/read_diagnostics.rs", 1);
  ("rollout", "src/ordinal.rs", 1);
  ("utils/model-facing-id", "src/lib.rs", 1);
  ("utils/path-uri", "src/environment_path_uri.rs", 1);
  ("utils/path-uri", "src/native_path_bytes.rs", 1) ]

let operand_census =
  [ ("method_call", 209); ("call", 63); ("await", 24);
    ("field", 16); ("ident", 2); ("double", 2);
    ("reference", 1); ("match_block", 1);
    ("macro_fragment", 1) ]

let continuation_census =
  [ ("semicolon", 171); ("chain", 75); ("comma", 24);
    ("close_paren", 20); ("close_brace", 12);
    ("open_brace", 10); ("else", 2); ("question", 2);
    ("comparison", 2); ("operator", 1) ]

let family_census =
  [ ("question_option", 156); ("question_io", 104);
    ("question_result", 52);
    ("question_serde_json", 6);
    ("question_macro_repetition", 1) ]

let callee_census =
  [ ("ok", 27); ("as_ref", 23); ("map_err", 21);
    ("take_value", 8); ("ok_or_else", 6) ]

(* Sites inside a closure, by crate, file and
   occurrence line: 15 occurrences, the
   local_aliases line carrying two.  At four of
   them the closure's Option family differs from
   the enclosing method's return family. *)
let closure_sites =
  [ ("protocol", "src/permissions.rs", 2029);
    ("protocol", "src/permissions/local_aliases.rs", 121);
    ("protocol", "src/permissions/local_aliases.rs", 126);
    ("protocol", "src/permissions/local_aliases.rs", 127);
    ("protocol", "src/permissions/local_aliases.rs", 138);
    ("protocol", "src/permissions/path_access.rs", 98);
    ("history", "src/initial_context_ids.rs", 29);
    ("history", "src/initial_context_ids.rs", 34);
    ("history", "src/lib.rs", 539);
    ("history", "src/retained_context.rs", 216);
    ("rollout", "src/compression.rs", 339);
    ("rollout", "src/recorder.rs", 1233);
    ("rollout", "src/recorder.rs", 1254);
    ("app-server-protocol",
     "src/protocol/live_thread_projection.rs", 224) ]

let count_where pred xs =
  List.fold_left
    (fun acc x -> if pred x then acc + 1 else acc)
    0 xs

let entry_crate (crate, _, _, _, _, _, _, _, _) = crate
let entry_file (_, file, _, _, _, _, _, _, _) = file
let entry_line (_, _, line, _, _, _, _, _, _) = line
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

let checks =
  [ ( "registry total, bodies and keywords",
      List.length entries = cluster_census.qr_total
      && List.length (body_keys entries)
         = cluster_census.qr_bodies
      && List.for_all
           (fun e ->
             Surface.family_of_keyword (entry_keyword e)
             <> None
             && Surface.is_continuation_name (form_part 1 e))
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
          = (if crate = "state" then 0
             else Body.count_of counts "question")
          && count_where
               (fun (crate', file', _, method_line, _,
                     method_name, _, _, _) ->
                 crate' = crate && file' = file
                 && method_line = line && method_name = name)
               state_entries
             = (if crate = "state" then
                  Body.count_of counts "question"
                else 0)
          && self_type <> "")
        all_bodies
      && List.for_all
           (fun (crate, file, _, method_line, self_type,
                 method_name, _, _, _) ->
             crate <> "state"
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
      cluster_census.qr_primary_total
      - cluster_census.qr_macro_bodied
      - cluster_census.qr_loop_transfer_bodied
      - cluster_census.qr_effect_bodied
      - cluster_census.qr_match_bodied
      - cluster_census.qr_let_bodied
      - cluster_census.qr_if_bodied
      - cluster_census.qr_question_bodied
      = cluster_census.qr_primary_remaining
      && remaining_by_lens = []
      && cluster_census.qr_state_bodied
         + cluster_census.qr_total
         = cluster_census.qr_lens_total
      && List.length state_entries + List.length entries
         = cluster_census.qr_lens_total );
    ( "question lens accounting per crate",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.qr_lens_total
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
      = cluster_census.qr_total
      && List.length file_census = 52
      && List.for_all
           (fun (crate, file, n) ->
             count_where
               (fun e ->
                 entry_crate e = crate
                 && entry_file e = file)
               entries
             = n)
           file_census );
    ( "operand census and parser agreement",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        operand_census
      = cluster_census.qr_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> form_part 0 e = form)
               entries
             = n)
           operand_census
      && List.for_all
           (fun e ->
             Surface.operand_form_name (entry_text e)
             = form_part 0 e)
           entries
      && count_where
           (fun e ->
             Core.operand_form_name
               (Core.operand_form (entry_text e))
             = "other")
           entries
         = 21 );
    ( "continuation census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        continuation_census
      = cluster_census.qr_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> form_part 1 e = form)
               entries
             = n)
           continuation_census
      && count_where
           (fun e -> form_part 1 e = "assign")
           entries
         = 0 );
    ( "error family census and bodies",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        family_census
      = cluster_census.qr_total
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
                   entry_keyword e = "question_option")
                 entries))
         = 66
      && List.length
           (body_keys
              (List.filter
                 (fun e -> entry_keyword e = "question_io")
                 entries))
         = 53
      && List.length
           (body_keys
              (List.filter
                 (fun e ->
                   entry_keyword e = "question_result")
                 entries))
         = 31
      && List.length
           (body_keys
              (List.filter
                 (fun e ->
                   entry_keyword e = "question_serde_json")
                 entries))
         = 5 );
    ( "callee census",
      List.for_all
        (fun (name, n) ->
          count_where
            (fun e -> Surface.callee_name (entry_text e) = name)
            entries
          = n)
        callee_census
      && count_where
           (fun e ->
             Surface.wrapper_of (entry_text e)
             = Core.Wrap_map_err)
           entries
         = 21
      && count_where
           (fun e ->
             Surface.wrapper_of (entry_text e)
             = Core.Wrap_transpose)
           entries
         = 1
      && count_where
           (fun e ->
             Surface.wrapper_of (entry_text e)
             = Core.Wrap_context)
           entries
         = 0 );
    ( "family and operand shapes",
      count_where
        (fun e ->
          entry_keyword e = "question_option"
          && Surface.callee_name (entry_text e) = "ok")
        entries
      = 27
      && count_where
           (fun e ->
             form_part 0 e = "await"
             && entry_keyword e = "question_io")
           entries
         = 24
      && count_where
           (fun e ->
             form_part 0 e = "field"
             && entry_keyword e = "question_option")
           entries
         = 16
      && count_where
           (fun e ->
             entry_keyword e = "question_serde_json"
             && form_part 0 e = "call")
           entries
         = 6 );
    ( "double, macro and closure sites",
      count_where
        (fun e -> form_part 0 e = "double")
        entries
      = 2
      && count_where
           (fun e -> form_part 1 e = "question")
           entries
         = 2
      && count_where
           (fun e ->
             entry_keyword e = "question_macro_repetition")
           entries
         = 1
      && count_where
           (fun e ->
             List.mem
               (entry_crate e, entry_file e, entry_line e)
               closure_sites)
           entries
         = 15
      && List.for_all
           (fun e ->
             Surface.ends_with "?" (entry_text e))
           entries );
    ( "busiest body and residual body coverage",
      List.fold_left
        (fun acc (crate, _, _, _, _, _, _, _, counts) ->
          if crate = "state" then acc
          else max acc (Body.count_of counts "question"))
        0 all_bodies
      = 15
      && count_where
           (fun (_, _, _, _, self_type, name, _, _, _) ->
             self_type = "Json<'a>" && name = "compare_fields")
           entries
         = 15
      && count_where
           (fun (crate, _, _, _, _, _, _, _, _) ->
             crate <> "state")
           all_bodies
         = 1164 ) ]

let check_count = List.length checks
