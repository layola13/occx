(* Completeness round 38 (2026-12-25), protocol line:
   inherent-method body occurrence census + registry
   agreement.  Method and semantics in
   codex_inherent_body_surface.ml.  Layer: the bodies of
   the 1,458 inherent methods of round 37 (1,414 source
   bodies, 13 macro-definition bodies counted as
   written, 14 expanded associated-const initializers,
   17 expanded tuple-constructor fn bodies), 21,597
   body-span lines, 5,457 primary-lens occurrences.
   The macro lens (324 occurrences, 24 paths, 207
   bodies) is bodied this round in the surface module
   and the macro registry; 5,133 primary occurrences
   remain, registered by lens below.  ococ overlap
   registered only; nothing reused. *)

module Surface = Codex_inherent_body_surface

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

let macro_entries = Codex_inherent_body_macro_registry.entries

type layer_census = {
  lb_methods : int;
  lb_source_bodies : int;
  lb_macro_definition_bodies : int;
  lb_expanded_const : int;
  lb_expanded_tuple_fn : int;
  lb_span_lines : int;
  lb_median_span : int;
  lb_primary_total : int;
  lb_macro_bodied : int;
  lb_primary_remaining : int;
  lb_zero_primary_bodies : int;
  lb_no_semicolon_bodies : int;
  lb_bodies_with_macro : int;
  lb_max_macro_per_body : int;
}

let layer_census =
  { lb_methods = 1458;
    lb_source_bodies = 1414;
    lb_macro_definition_bodies = 13;
    lb_expanded_const = 14;
    lb_expanded_tuple_fn = 17;
    lb_span_lines = 21597;
    lb_median_span = 8;
    lb_primary_total = 5457;
    lb_macro_bodied = 324;
    lb_primary_remaining = 5133;
    lb_zero_primary_bodies = 549;
    lb_no_semicolon_bodies = 774;
    lb_bodies_with_macro = 207;
    lb_max_macro_per_body = 7 }

(* Lens totals in Surface.lens_order: 14 primary, then
   14 secondary.  The remaining column is the primary
   total minus the bodied macro lens; secondary lenses
   are overlapping registrations, never added in. *)
let lens_totals =
  [ ("let", 1738); ("macro", 324); ("if", 840); ("match", 366);
    ("for", 141); ("while", 9); ("loop", 7); ("return", 446);
    ("break", 14); ("continue", 42); ("question", 961);
    ("await", 557); ("async_block", 8); ("unsafe", 4);
    ("let_mut", 245); ("if_let", 211); ("while_let", 3);
    ("let_else", 96); ("semicolon", 3204); ("match_arm", 1215);
    ("method_call", 7194); ("clone", 484); ("to_string", 209);
    ("unwrap", 0); ("expect", 0); ("closure_approx", 953);
    ("move_closure", 12); ("else", 258) ]

(* Remaining primary occurrences by lens after the macro
   cluster: every primary lens except macro, in full. *)
let remaining_by_lens =
  List.filter
    (fun (name, _) -> Surface.lens_is_primary name && name <> "macro")
    lens_totals

type crate_census = {
  bc_crate : string;
  bc_methods : int;
  bc_span_lines : int;
  bc_primary : int;
  bc_macro : int;
}

let crate_censuses =
  [ { bc_crate = "protocol"; bc_methods = 566; bc_span_lines = 6549;
      bc_primary = 1077; bc_macro = 115 };
    { bc_crate = "history"; bc_methods = 92; bc_span_lines = 1226;
      bc_primary = 246; bc_macro = 5 };
    { bc_crate = "rollout"; bc_methods = 151; bc_span_lines = 2463;
      bc_primary = 730; bc_macro = 52 };
    { bc_crate = "state"; bc_methods = 294; bc_span_lines = 6660;
      bc_primary = 2263; bc_macro = 79 };
    { bc_crate = "app-server-protocol"; bc_methods = 185;
      bc_span_lines = 2702; bc_primary = 551; bc_macro = 35 };
    { bc_crate = "prompts"; bc_methods = 60; bc_span_lines = 771;
      bc_primary = 108; bc_macro = 5 };
    { bc_crate = "utils/absolute-path"; bc_methods = 17;
      bc_span_lines = 120; bc_primary = 42; bc_macro = 4 };
    { bc_crate = "utils/string"; bc_methods = 1; bc_span_lines = 7;
      bc_primary = 0; bc_macro = 0 };
    { bc_crate = "utils/output-truncation"; bc_methods = 1;
      bc_span_lines = 6; bc_primary = 1; bc_macro = 0 };
    { bc_crate = "utils/json-equality"; bc_methods = 5;
      bc_span_lines = 96; bc_primary = 65; bc_macro = 1 };
    { bc_crate = "utils/path-uri"; bc_methods = 66;
      bc_span_lines = 869; bc_primary = 344; bc_macro = 26 };
    { bc_crate = "utils/model-facing-id"; bc_methods = 19;
      bc_span_lines = 125; bc_primary = 30; bc_macro = 2 };
    { bc_crate = "utils/redacted-string"; bc_methods = 1;
      bc_span_lines = 3; bc_primary = 0; bc_macro = 0 } ]

(* Body-span buckets: span = body end line - body start
   line + 1 (the 31 span-1 bodies are the expanded
   CodexErr items). *)
let span_buckets =
  [ ("1", 31); ("2-5", 457); ("6-10", 412); ("11-25", 353);
    ("26-50", 138); ("51-100", 49); ("100+", 18) ]

let span_bucket span =
  if span = 1 then "1"
  else if span <= 5 then "2-5"
  else if span <= 10 then "6-10"
  else if span <= 25 then "11-25"
  else if span <= 50 then "26-50"
  else if span <= 100 then "51-100"
  else "100+"

(* Macro path census over the 324 bodied occurrences. *)
let macro_path_census =
  [ ("matches", 103); ("format", 52); ("vec", 42); ("ensure", 20);
    ("warn", 17); ("anyhow::bail", 17); ("cfg", 15);
    ("anyhow::anyhow", 13); ("unreachable", 8); ("error", 6);
    ("tracing::warn", 6); ("serde_json::json", 4);
    ("format_description", 4); ("tracing::error", 3); ("trace", 3);
    ("debug_assert", 3); ("env", 1); ("tracing::debug", 1);
    ("info", 1); ("anyhow::ensure", 1); ("tokio::select", 1);
    ("include_str", 1); ("assert", 1);
    ("serialization_scope_expr", 1) ]

let macro_delimiter_census =
  [ ("(", 281); ("[", 42); ("{", 1) ]

let count_where pred entries =
  List.fold_left (fun acc e -> if pred e then acc + 1 else acc) 0 entries

let sum_where f entries =
  List.fold_left (fun acc e -> acc + f e) 0 entries

let body_span (_, _, _, _, _, start_line, end_line, _, _) =
  end_line - start_line + 1

let body_counts (_, _, _, _, _, _, _, _, counts) = counts

let checks =
  [ ( "registry total",
      List.length all_bodies = layer_census.lb_methods
      && List.length Codex_inherent_body_registry_core.entries = 1273
      && List.length Codex_inherent_body_registry_app_server.entries
         = 185
      && List.length macro_entries = layer_census.lb_macro_bodied );
    ( "body kind census",
      count_where
        (fun (_, _, _, _, _, _, _, kind, _) -> kind = "source")
        all_bodies
      = layer_census.lb_source_bodies
      && count_where
           (fun (_, _, _, _, _, _, _, kind, _) ->
             kind = "macro-definition")
           all_bodies
         = layer_census.lb_macro_definition_bodies
      && count_where
           (fun (_, _, _, _, _, _, _, kind, _) ->
             kind = "expanded-const")
           all_bodies
         = layer_census.lb_expanded_const
      && count_where
           (fun (_, _, _, _, _, _, _, kind, _) ->
             kind = "expanded-tuple-fn")
           all_bodies
         = layer_census.lb_expanded_tuple_fn
      && layer_census.lb_source_bodies
         + layer_census.lb_macro_definition_bodies
         + layer_census.lb_expanded_const
         + layer_census.lb_expanded_tuple_fn
         = layer_census.lb_methods );
    ( "agreement with method signature registry",
      let signatures =
        Codex_method_signature_registry_core.entries
        @ Codex_method_signature_registry_app_server.entries
      in
      count_where
        (fun (_, _, _, _, kind, _, _, _, _, _) -> kind = "inherent")
        signatures
      = layer_census.lb_methods
      && List.for_all
           (fun (crate, file, line, self_type, name, _, _, _, _) ->
             List.exists
               (fun (crate', file', line', _, kind, _, self_type',
                     name', _, _) ->
                 crate' = crate && file' = file && line' = line
                 && self_type' = self_type && name' = name
                 && kind = "inherent")
               signatures)
           all_bodies );
    ( "lens totals agreement",
      List.length lens_totals = List.length Surface.lens_order
      && List.for_all
           (fun (name, total) ->
             sum_where
               (fun e -> Surface.count_of (body_counts e) name)
               all_bodies
             = total)
           lens_totals
      && List.for_all
           (fun e -> List.length (body_counts e) = 28)
           all_bodies );
    ( "primary total and remaining",
      sum_where
        (fun e -> Surface.primary_total_of (body_counts e))
        all_bodies
      = layer_census.lb_primary_total
      && List.fold_left
           (fun acc (name, total) ->
             if Surface.lens_is_primary name then acc + total else acc)
           0 lens_totals
         = layer_census.lb_primary_total
      && List.fold_left (fun acc (_, total) -> acc + total) 0
           remaining_by_lens
         = layer_census.lb_primary_remaining
      && layer_census.lb_primary_total - layer_census.lb_macro_bodied
         = layer_census.lb_primary_remaining );
    ( "per-crate census",
      List.for_all
        (fun c ->
          let sub =
            List.filter
              (fun (crate, _, _, _, _, _, _, _, _) ->
                crate = c.bc_crate)
              all_bodies
          in
          List.length sub = c.bc_methods
          && sum_where body_span sub = c.bc_span_lines
          && sum_where
               (fun e -> Surface.primary_total_of (body_counts e))
               sub
             = c.bc_primary
          && sum_where
               (fun e -> Surface.count_of (body_counts e) "macro")
               sub
             = c.bc_macro)
        crate_censuses
      && List.fold_left (fun acc c -> acc + c.bc_methods) 0
           crate_censuses
         = layer_census.lb_methods
      && List.fold_left (fun acc c -> acc + c.bc_primary) 0
           crate_censuses
         = layer_census.lb_primary_total );
    ( "span census",
      sum_where body_span all_bodies = layer_census.lb_span_lines
      && (let spans =
            List.sort compare (List.map body_span all_bodies)
          in
          List.nth spans (List.length spans / 2)
          = layer_census.lb_median_span)
      && List.for_all
           (fun (bucket, n) ->
             count_where
               (fun e -> span_bucket (body_span e) = bucket)
               all_bodies
             = n)
           span_buckets
      && List.fold_left (fun acc (_, n) -> acc + n) 0 span_buckets
         = layer_census.lb_methods );
    ( "body shape census",
      count_where
        (fun e -> Surface.primary_total_of (body_counts e) = 0)
        all_bodies
      = layer_census.lb_zero_primary_bodies
      && count_where
           (fun e ->
             Surface.count_of (body_counts e) "semicolon" = 0)
           all_bodies
         = layer_census.lb_no_semicolon_bodies
      && count_where
           (fun e -> Surface.count_of (body_counts e) "macro" > 0)
           all_bodies
         = layer_census.lb_bodies_with_macro
      && List.fold_left
           (fun acc e ->
             max acc (Surface.count_of (body_counts e) "macro"))
           0 all_bodies
         = layer_census.lb_max_macro_per_body );
    ( "expanded CodexErr bodies",
      List.for_all
        (fun e ->
          let crate, file, _, _, _, _, _, kind, counts = e in
          if kind = "expanded-const" then
            crate = "protocol" && file = "src/error.rs"
            && body_span e = 1
            && Surface.primary_total_of counts = 0
            && Surface.count_of counts "semicolon" = 1
          else if kind = "expanded-tuple-fn" then
            crate = "protocol" && file = "src/error.rs"
            && body_span e = 1
            && Surface.primary_total_of counts = 0
            && Surface.count_of counts "method_call" = 1
          else true)
        all_bodies );
    ( "zero lenses",
      sum_where
        (fun e -> Surface.count_of (body_counts e) "unwrap")
        all_bodies
      = 0
      && sum_where
           (fun e -> Surface.count_of (body_counts e) "expect")
           all_bodies
         = 0
      && not
           (List.exists
              (fun (_, _, _, _, _, _, path, _, _) ->
                List.mem (Surface.macro_leaf path)
                  [ "panic"; "todo"; "unimplemented" ])
              macro_entries) );
    ( "macro path census",
      List.length macro_path_census = 24
      && List.fold_left (fun acc (_, n) -> acc + n) 0
           macro_path_census
         = layer_census.lb_macro_bodied
      && List.for_all
           (fun (path, n) ->
             count_where
               (fun (_, _, _, _, _, _, path', _, _) -> path' = path)
               macro_entries
             = n)
           macro_path_census );
    ( "macro delimiter census",
      List.for_all
        (fun (delim, n) ->
          count_where
            (fun (_, _, _, _, _, _, _, delim', _) -> delim' = delim)
            macro_entries
          = n)
        macro_delimiter_census
      && List.for_all
           (fun (_, _, _, _, _, _, _, delim, text) ->
             let mi = Surface.parse_invocation text in
             String.make 1 mi.Surface.mi_delimiter = delim
             && Surface.delimiter_is_conventional mi)
           macro_entries );
    ( "macro registry per-method agreement",
      List.for_all
        (fun (crate, file, line, _, name, _, _, _, counts) ->
          count_where
            (fun (crate', file', _, method_line, _, method_name, _, _, _) ->
              crate' = crate && file' = file && method_line = line
              && method_name = name)
            macro_entries
          = Surface.count_of counts "macro")
        all_bodies
      && List.for_all
           (fun (crate, file, _, method_line, self_type, method_name, _,
                 _, _) ->
             List.exists
               (fun (crate', file', line, self_type', name, _, _, _,
                     _) ->
                 crate' = crate && file' = file && line = method_line
                 && self_type' = self_type && name = method_name)
               all_bodies)
           macro_entries );
    ( "macro parse agreement on all occurrences",
      List.for_all
        (fun (_, _, _, _, _, _, path, delim, text) ->
          let mi = Surface.parse_invocation text in
          mi.Surface.mi_path = path
          && String.make 1 mi.Surface.mi_delimiter = delim
          && Surface.macro_family path <> Surface.Fam_other
             || path = "serialization_scope_expr")
        macro_entries ) ]

let check_count = List.length checks
