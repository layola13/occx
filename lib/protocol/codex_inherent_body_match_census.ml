(* Completeness round 41 (2026-12-25), protocol line:
   inherent-method body match census and registry
   agreement.  Method and semantics in
   codex_inherent_body_match_surface.ml.  Layer: one
   primary lens of the round-38 body occurrence census
   bodied whole -- match 366 occurrences in 300 of the
   1,458 inherent bodies (protocol 162,
   app-server-protocol 61, rollout 51, history 37,
   state 33, utils/path-uri 11, prompts 6,
   utils/json-equality 2, utils/model-facing-id 2,
   utils/absolute-path 1; 353 in source bodies, 13 in
   macro_rules definition bodies, 12 as a single
   repetition arm and one as a repetition arm plus 2
   concrete arms).  With the round-38 macro lens (324), the
   round-39 loop/transfer cluster (659) and the
   round-40 effect cluster (569) bodied, primary body
   occurrences remaining are 3,539 of 5,457: let
   1,738, if 840, question 961.  The count is a raw
   occurrence sum across lenses, including
   already-bodied assert occurrences with no
   equivalent deduction.  The secondary match_arm lens
   (1,215) is accounted for here: 1,213 arms as
   written in the 366 matches plus the 2 select! arms
   in the one body with no match keyword; other
   secondary overlapping lenses stay registered in the
   round-38 census and are never added in.  ococ
   overlap registered only; nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_match_surface

let entries = Codex_inherent_body_match_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  mt_total : int;
  mt_bodies : int;
  mt_primary_total : int;
  mt_macro_bodied : int;
  mt_loop_transfer_bodied : int;
  mt_effect_bodied : int;
  mt_bodied : int;
  mt_primary_remaining : int;
  mt_arms : int;
}

let cluster_census =
  { mt_total = 366;
    mt_bodies = 300;
    mt_primary_total = 5457;
    mt_macro_bodied = 324;
    mt_loop_transfer_bodied = 659;
    mt_effect_bodied = 569;
    mt_bodied = 366;
    mt_primary_remaining = 3539;
    mt_arms = 1213 }

(* Remaining primary lenses after the macro,
   loop/transfer, effect and match clusters, in
   round-38 lens order. *)
let remaining_by_lens =
  [ ("let", 1738); ("if", 840); ("question", 961) ]

let crate_census =
  [ ("protocol", 162); ("app-server-protocol", 61);
    ("rollout", 51); ("history", 37); ("state", 33);
    ("utils/path-uri", 11); ("prompts", 6);
    ("utils/json-equality", 2);
    ("utils/model-facing-id", 2);
    ("utils/absolute-path", 1) ]

let scrutinee_census =
  [ ("self", 125); ("ident", 120); ("ref", 37);
    ("method_call", 34); ("field_path", 21);
    ("call", 15); ("tuple", 11); ("question", 3) ]

let pattern_census =
  [ ("tuple_variant", 359); ("path", 313);
    ("struct", 207); ("or", 128); ("wildcard", 76);
    ("string_literal", 51); ("binding_or_const", 30);
    ("tuple", 30); ("macro_metavar", 13);
    ("at_binding", 2); ("slice", 1);
    ("numeric_literal", 3) ]

(* Arm counts as written, widest last. *)
let arm_count_census =
  [ (1, 18); (2, 193); (3, 82); (4, 34); (5, 11);
    (6, 7); (7, 6); (8, 1); (9, 1); (10, 1); (13, 1);
    (15, 2); (17, 1); (18, 1); (19, 2); (22, 1);
    (23, 1); (25, 1); (32, 1); (43, 1) ]

let count_where pred xs =
  List.fold_left
    (fun acc x -> if pred x then acc + 1 else acc)
    0 xs

let entry_crate (crate, _, _, _, _, _, _, _, _) = crate
let entry_form (_, _, _, _, _, _, _, form, _) = form
let entry_text (_, _, _, _, _, _, _, _, text) = text

let parsed =
  List.map (fun e -> (e, Surface.parse_match (entry_text e))) entries

let all_arms =
  List.concat_map (fun (_, mx) -> mx.Surface.mx_arms) parsed

let checks =
  [ ( "registry total and bodies",
      List.length entries = cluster_census.mt_total
      && (let keys =
            List.map
              (fun (crate, file, _, method_line, _, _, _, _, _) ->
                (crate, file, method_line))
              entries
          in
          List.length (List.sort_uniq compare keys)
          = cluster_census.mt_bodies)
      && List.for_all
           (fun (_, _, _, _, _, _, keyword, _, _) ->
             keyword = "match")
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
          = Body.count_of counts "match"
          && self_type <> "")
        all_bodies
      && List.for_all
           (fun (crate, file, _, method_line, self_type,
                 method_name, _, _, _) ->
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
      cluster_census.mt_primary_total
      - cluster_census.mt_macro_bodied
      - cluster_census.mt_loop_transfer_bodied
      - cluster_census.mt_effect_bodied
      - cluster_census.mt_bodied
      = cluster_census.mt_primary_remaining
      && List.fold_left
           (fun acc (_, n) -> acc + n)
           0 remaining_by_lens
         = cluster_census.mt_primary_remaining
      && List.for_all
           (fun (name, _) -> Body.lens_is_primary name)
           remaining_by_lens );
    ( "per-crate census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.mt_total
      && List.for_all
           (fun (crate, n) ->
             count_where
               (fun e -> entry_crate e = crate)
               entries
             = n)
           crate_census );
    ( "scrutinee form census and parser agreement",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        scrutinee_census
      = cluster_census.mt_total
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e -> entry_form e = form)
               entries
             = n)
           scrutinee_census
      && List.for_all
           (fun (e, mx) ->
             Surface.scrutinee_shape_name mx.Surface.mx_shape
             = entry_form e
             && Surface.starts_with "match " (entry_text e))
           parsed );
    ( "arm total and match_arm lens accounting",
      List.length all_arms = cluster_census.mt_arms
      && List.fold_left
           (fun acc (_, _, _, _, _, _, _, _, counts) ->
             acc + Body.count_of counts "match_arm")
           0 all_bodies
         = cluster_census.mt_arms + 2
      && count_where
           (fun (_, _, _, _, _, _, _, _, counts) ->
             Body.count_of counts "match" = 0
             && Body.count_of counts "match_arm" > 0)
           all_bodies
         = 1 );
    ( "per-body arm agreement with match_arm lens",
      List.for_all
        (fun (crate, file, line, _, name, _, _, _, counts) ->
          Body.count_of counts "match" = 0
          || List.fold_left
               (fun acc ((crate', file', _, method_line, _,
                           method_name, _, _, _), mx) ->
                 if
                   crate' = crate && file' = file
                   && method_line = line && method_name = name
                 then acc + List.length mx.Surface.mx_arms
                 else acc)
               0 parsed
             = Body.count_of counts "match_arm")
        all_bodies );
    ( "arm count distribution and widest match",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        arm_count_census
      = cluster_census.mt_total
      && List.for_all
           (fun (arms, n) ->
             count_where
               (fun (_, mx) ->
                 List.length mx.Surface.mx_arms = arms)
               parsed
             = n)
           arm_count_census
      && List.fold_left
           (fun acc (_, mx) ->
             max acc (List.length mx.Surface.mx_arms))
           0 parsed
         = 43 );
    ( "pattern shape census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        pattern_census
      = cluster_census.mt_arms
      && List.for_all
           (fun (shape, n) ->
             count_where
               (fun arm ->
                 Surface.pattern_shape_name
                   (Surface.pattern_shape arm.Surface.ma_pattern)
                 = shape)
               all_arms
             = n)
           pattern_census );
    ( "guard, wildcard, or and rest arms",
      count_where Surface.arm_has_guard all_arms = 46
      && count_where
           (fun (_, mx) ->
             List.exists Surface.arm_has_guard mx.Surface.mx_arms)
           parsed
         = 39
      && count_where Surface.arm_is_wildcard all_arms = 76
      && count_where
           (fun (_, mx) ->
             List.exists Surface.arm_is_wildcard
               mx.Surface.mx_arms)
           parsed
         = 75
      && count_where Surface.arm_is_or all_arms = 128
      && count_where Surface.arm_has_rest all_arms = 197
      && count_where Surface.arm_is_block_body all_arms = 240 );
    ( "macro repetition and single-arm matches",
      count_where
        (fun (_, mx) -> mx.Surface.mx_macro_repetition)
        parsed
      = 13
      && count_where
           (fun (_, mx) ->
             mx.Surface.mx_macro_repetition
             && List.length mx.Surface.mx_arms = 1)
           parsed
         = 12
      && count_where
           (fun (_, mx) ->
             (not mx.Surface.mx_macro_repetition)
             && List.length mx.Surface.mx_arms = 1)
           parsed
         = 6 );
    ( "nesting and busiest body",
      List.fold_left
        (fun acc e ->
          acc + Surface.count_match_keywords (entry_text e) - 1)
        0 entries
      = 44
      && List.fold_left
           (fun acc (_, _, _, _, _, _, _, _, counts) ->
             max acc (Body.count_of counts "match"))
           0 all_bodies
         = 6
      && count_where
           (fun e -> entry_form e = "self")
           entries
         = 125 ) ]

let check_count = List.length checks
