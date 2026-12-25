(* Completeness round 39 (2026-12-25), protocol line:
   inherent-method body iteration / abrupt-transfer
   census and registry agreement.  Method and
   semantics in
   codex_inherent_body_loop_transfer_surface.ml.
   Layer: six primary lenses of the round-38 body
   occurrence census bodied whole as one cluster --
   for 141, while 9, loop 7, return 446, break 14,
   continue 42; 659 occurrences in 286 of the 1,458
   inherent bodies (per keyword bodies: for 98, while
   7, loop 6, return 243, break 10, continue 21; per
   crate: protocol 195, state 162, rollout 108,
   app-server-protocol 60, utils/path-uri 57, history
   53, utils/absolute-path 9, utils/json-equality 8,
   utils/model-facing-id 4, prompts 3, and none in
   utils/string, utils/output-truncation or
   utils/redacted-string).  With the round-38 macro
   lens (324) bodied, primary body occurrences
   remaining are 4,474 of 5,457: let 1,738, if 840,
   match 366, question 961, await 557, async block 8,
   unsafe 4.  The count is a raw occurrence sum across
   lenses, including already-bodied assert occurrences
   with no equivalent deduction; secondary overlapping
   lenses stay registered in the round-38 census and
   are never added in.  ococ overlap registered only;
   nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_loop_transfer_surface

let entries = Codex_inherent_body_loop_transfer_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  lt_total : int;
  lt_bodies : int;
  lt_primary_total : int;
  lt_macro_bodied : int;
  lt_bodied : int;
  lt_primary_remaining : int;
}

let cluster_census =
  { lt_total = 659;
    lt_bodies = 286;
    lt_primary_total = 5457;
    lt_macro_bodied = 324;
    lt_bodied = 659;
    lt_primary_remaining = 4474 }

let keyword_census =
  [ ("for", 141, 98); ("while", 9, 7); ("loop", 7, 6);
    ("return", 446, 243); ("break", 14, 10);
    ("continue", 42, 21) ]

(* Remaining primary lenses after the macro and
   loop/transfer clusters, in round-38 lens order. *)
let remaining_by_lens =
  [ ("let", 1738); ("if", 840); ("match", 366);
    ("question", 961); ("await", 557);
    ("async_block", 8); ("unsafe", 4) ]

let crate_census =
  [ ("protocol", 195); ("state", 162); ("rollout", 108);
    ("app-server-protocol", 60); ("utils/path-uri", 57);
    ("history", 53); ("utils/absolute-path", 9);
    ("utils/json-equality", 8);
    ("utils/model-facing-id", 4); ("prompts", 3) ]

let terminator_census =
  [ ("for", "brace", 141); ("while", "brace", 9);
    ("loop", "bare", 7); ("return", "semicolon", 422);
    ("return", "comma", 24);
    ("break", "semicolon", 12); ("break", "comma", 2);
    ("continue", "semicolon", 39);
    ("continue", "comma", 3) ]

let return_class_census =
  [ ("ok", 121); ("err", 87); ("none", 61); ("bare", 44);
    ("bool", 44); ("expr", 23); ("self", 20);
    ("path", 18); ("some", 16); ("struct_literal", 4);
    ("paren", 4); ("macro", 2); ("conditional", 2);
    ("tuple_ctor", 0) ]

let count_where pred xs =
  List.fold_left
    (fun acc x -> if pred x then acc + 1 else acc)
    0 xs

let entry_keyword (_, _, _, _, _, _, kw, _, _, _) = kw
let entry_text (_, _, _, _, _, _, _, _, _, text) = text

let bodies_with keyword =
  let keys =
    List.filter_map
      (fun (crate, file, _, method_line, _, _, kw, _, _, _) ->
        if kw = keyword then
          Some (crate, file, method_line)
        else None)
      entries
  in
  List.length (List.sort_uniq compare keys)

let checks =
  [ ( "registry total and keyword census",
      List.length entries = cluster_census.lt_total
      && List.fold_left
           (fun acc (_, n, _) -> acc + n)
           0 keyword_census
         = cluster_census.lt_total
      && List.for_all
           (fun (kw, n, bodies) ->
             count_where
               (fun e -> entry_keyword e = kw)
               entries
             = n
             && bodies_with kw = bodies)
           keyword_census
      && (let keys =
            List.map
              (fun (crate, file, _, method_line, _, _, _, _,
                    _, _) ->
                (crate, file, method_line))
              entries
          in
          List.length (List.sort_uniq compare keys)
          = cluster_census.lt_bodies) );
    ( "per-method agreement with body registry",
      List.for_all
        (fun (crate, file, line, self_type, name, _, _, _,
              counts) ->
          List.for_all
            (fun (kw, _, _) ->
              count_where
                (fun (crate', file', _, method_line, _,
                      method_name, kw', _, _, _) ->
                  crate' = crate && file' = file
                  && method_line = line
                  && method_name = name && kw' = kw)
                entries
              = Body.count_of counts kw)
            keyword_census
          && self_type <> "")
        all_bodies
      && List.for_all
           (fun (crate, file, _, method_line, self_type,
                 method_name, _, _, _, _) ->
             List.exists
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
      - cluster_census.lt_bodied
      = cluster_census.lt_primary_remaining
      && List.fold_left
           (fun acc (_, n) -> acc + n)
           0 remaining_by_lens
         = cluster_census.lt_primary_remaining
      && List.for_all
           (fun (name, _) -> Body.lens_is_primary name)
           remaining_by_lens );
    ( "per-crate census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.lt_total
      && List.for_all
           (fun (crate, n) ->
             count_where
               (fun (crate', _, _, _, _, _, _, _, _, _) ->
                 crate' = crate)
               entries
             = n)
           crate_census );
    ( "terminator census",
      List.for_all
        (fun (kw, term, n) ->
          count_where
            (fun e ->
              entry_keyword e = kw
              && (let _, _, _, _, _, _, _, _, term', _ = e in
                  term' = term))
            entries
          = n)
        terminator_census
      && List.fold_left
           (fun acc (_, _, n) -> acc + n)
           0 terminator_census
         = cluster_census.lt_total );
    ( "no labels, bare break and continue",
      List.for_all
        (fun (_, _, _, _, _, _, kw, label, _, text) ->
          label = ""
          && Body.starts_with kw text
          && (kw <> "break" && kw <> "continue"
              || text = kw))
        entries );
    ( "return value class census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        return_class_census
      = 446
      && List.for_all
           (fun (class_name, n) ->
             count_where
               (fun e ->
                 entry_keyword e = "return"
                 && Surface.return_value_class_name
                      (Surface.classify_return_value
                         (Surface.parse_transfer
                            (entry_text e))
                           .Surface.tr_value)
                    = class_name)
               entries
             = n)
           return_class_census );
    ( "for pattern and iterable census",
      let headers =
        List.filter_map
          (fun e ->
            if entry_keyword e = "for" then
              Some
                (Surface.parse_loop_header ~label:""
                   (entry_text e))
            else None)
          entries
      in
      List.length headers = 141
      && count_where
           (fun h ->
             match h.Surface.lh_pattern with
             | Some p -> (
                 match Surface.pattern_shape p with
                 | Surface.Pattern_ident _ -> true
                 | _ -> false)
             | None -> false)
           headers
         = 121
      && count_where
           (fun h ->
             match h.Surface.lh_pattern with
             | Some p ->
                 Surface.pattern_shape p
                 = Surface.Pattern_tuple 2
             | None -> false)
           headers
         = 20
      && count_where
           (fun h ->
             match h.Surface.lh_source with
             | Some s ->
                 Surface.iterable_borrow s
                 = Surface.Borrow_shared
             | None -> false)
           headers
         = 27
      && count_where
           (fun h ->
             match h.Surface.lh_source with
             | Some s ->
                 Surface.iterable_borrow s
                 = Surface.Borrow_mut
             | None -> false)
           headers
         = 9
      && count_where
           (fun h ->
             match h.Surface.lh_source with
             | Some s ->
                 Surface.iterable_borrow s
                 = Surface.Borrow_value
             | None -> false)
           headers
         = 105
      && count_where
           (fun h ->
             match h.Surface.lh_source with
             | Some s -> Surface.iterable_is_range s
             | None -> false)
           headers
         = 1 );
    ( "while-let agreement with secondary lens",
      let headers =
        List.filter_map
          (fun e ->
            if entry_keyword e = "while" then
              Some
                (Surface.parse_loop_header ~label:""
                   (entry_text e))
            else None)
          entries
      in
      List.length headers = 9
      && count_where
           (fun h -> h.Surface.lh_is_while_let)
           headers
         = 3
      && count_where
           (fun h -> h.Surface.lh_condition <> None)
           headers
         = 6
      && List.fold_left
           (fun acc (_, _, _, _, _, _, _, _, counts) ->
             acc + Body.count_of counts "while_let")
           0 all_bodies
         = 3 );
    ( "plain loop census",
      count_where
        (fun e ->
          entry_keyword e = "loop"
          && (Surface.parse_loop_header ~label:""
                (entry_text e))
               .Surface.lh_kind
             = Surface.Loop_plain)
        entries
      = 7
      && count_where
           (fun (crate, _, _, _, _, _, kw, _, _, _) ->
             kw = "loop" && crate = "rollout")
           entries
         = 5
      && count_where
           (fun (crate, _, _, _, _, _, kw, _, _, _) ->
             kw = "loop" && crate = "state")
           entries
         = 2 ) ]

let check_count = List.length checks
