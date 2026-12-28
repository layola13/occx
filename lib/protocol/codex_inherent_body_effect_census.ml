(* Completeness round 40 (2026-12-25), protocol line:
   inherent-method body effect census and registry
   agreement.  Method and semantics in
   codex_inherent_body_effect_surface.ml.  Layer:
   three primary lenses of the round-38 body
   occurrence census bodied whole as one cluster --
   await 557, async block 8, unsafe 4; 569 occurrences
   in 230 of the 1,458 inherent bodies (per keyword
   bodies: await 230, async block 8, unsafe 2; per
   crate: state 488, rollout 81, and none in protocol,
   app-server-protocol, history, prompts or the named
   utils subcrates).  With the round-38 macro lens
   (324) and the round-39 loop/transfer cluster (659)
   bodied, primary body occurrences remaining are
   3,905 of 5,457: let 1,738, if 840, match 366,
   question 961.  The count is a raw occurrence sum
   across lenses, including already-bodied assert
   occurrences with no equivalent deduction; the 363
   [await?] sites overlap the question lens and are
   not deducted from it.  Secondary overlapping lenses
   stay registered in the round-38 census and are
   never added in.  ococ overlap registered only;
   nothing reused. *)

module Body = Codex_inherent_body_surface
module Surface = Codex_inherent_body_effect_surface

let entries = Codex_inherent_body_effect_registry.entries

let all_bodies =
  Codex_inherent_body_registry_core.entries
  @ Codex_inherent_body_registry_app_server.entries

type cluster_census = {
  ef_total : int;
  ef_bodies : int;
  ef_primary_total : int;
  ef_macro_bodied : int;
  ef_loop_transfer_bodied : int;
  ef_bodied : int;
  ef_primary_remaining : int;
}

let cluster_census =
  { ef_total = 569;
    ef_bodies = 230;
    ef_primary_total = 5457;
    ef_macro_bodied = 324;
    ef_loop_transfer_bodied = 659;
    ef_bodied = 569;
    ef_primary_remaining = 3905 }

let keyword_census =
  [ ("await", 557, 230); ("async_block", 8, 8);
    ("unsafe", 4, 2) ]

(* Remaining primary lenses after the macro,
   loop/transfer and effect clusters, in round-38
   lens order. *)
let remaining_by_lens =
  [ ("let", 1738); ("if", 840); ("match", 366);
    ("question", 961) ]

let crate_census = [ ("state", 488); ("rollout", 81) ]

let await_crate_census = [ ("state", 478); ("rollout", 79) ]

let following_census =
  [ ("question", 363); ("close_brace", 66);
    ("semicolon", 55); ("chain", 43);
    ("open_brace", 23); ("comma", 3);
    ("close_paren", 2); ("else", 2) ]

let receiver_shape_census =
  [ ("call", 547); ("async_block", 3); ("ident", 7) ]

let receiver_root_census =
  [ ("local", 203); ("sqlx_path", 155); ("self", 136);
    ("other_path", 23); ("Self_path", 20);
    ("tokio_path", 17); ("async_block", 3) ]

let final_call_census =
  [ ("execute", 50); ("execute_with_busy_retry", 46);
    ("commit", 42); ("fetch_optional", 35);
    ("fetch_all", 28); ("close", 27);
    ("begin_immediate", 21); ("fetch_one", 18);
    ("rollback", 12) ]

let async_form_census =
  [ ("move_spawned", 3); ("plain_awaited", 3);
    ("plain_closure", 2) ]

let unsafe_form_census =
  [ ("ffi_call", 2); ("raw_deref", 1);
    ("fn_pointer_call", 1) ]

let count_where pred xs =
  List.fold_left
    (fun acc x -> if pred x then acc + 1 else acc)
    0 xs

let entry_keyword (_, _, _, _, _, _, kw, _, _) = kw
let entry_form (_, _, _, _, _, _, _, form, _) = form
let entry_text (_, _, _, _, _, _, _, _, text) = text

let bodies_with keyword =
  let keys =
    List.filter_map
      (fun (crate, file, _, method_line, _, _, kw, _, _) ->
        if kw = keyword then
          Some (crate, file, method_line)
        else None)
      entries
  in
  List.length (List.sort_uniq compare keys)

let await_entries =
  List.filter (fun e -> entry_keyword e = "await") entries

let await_receiver e =
  (Surface.parse_await_site ~form:(entry_form e)
     (entry_text e))
    .Surface.aw_receiver

let count_substr sub s =
  let ls = String.length sub and n = String.length s in
  let rec go i acc =
    if i + ls > n then acc
    else if String.sub s i ls = sub then go (i + ls) (acc + 1)
    else go (i + 1) acc
  in
  if ls = 0 then 0 else go 0 0

let checks =
  [ ( "registry total and keyword census",
      List.length entries = cluster_census.ef_total
      && List.fold_left
           (fun acc (_, n, _) -> acc + n)
           0 keyword_census
         = cluster_census.ef_total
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
              (fun (crate, file, _, method_line, _, _, _,
                    _, _) ->
                (crate, file, method_line))
              entries
          in
          List.length (List.sort_uniq compare keys)
          = cluster_census.ef_bodies) );
    ( "per-method agreement with body registry",
      List.for_all
        (fun (crate, file, line, self_type, name, _, _,
              _, counts) ->
          List.for_all
            (fun (kw, _, _) ->
              count_where
                (fun (crate', file', _, method_line, _,
                      method_name, kw', _, _) ->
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
      cluster_census.ef_primary_total
      - cluster_census.ef_macro_bodied
      - cluster_census.ef_loop_transfer_bodied
      - cluster_census.ef_bodied
      = cluster_census.ef_primary_remaining
      && List.fold_left
           (fun acc (_, n) -> acc + n)
           0 remaining_by_lens
         = cluster_census.ef_primary_remaining
      && List.for_all
           (fun (name, _) -> Body.lens_is_primary name)
           remaining_by_lens );
    ( "per-crate census, state and rollout only",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        crate_census
      = cluster_census.ef_total
      && List.for_all
           (fun (crate, n) ->
             count_where
               (fun (crate', _, _, _, _, _, _, _, _) ->
                 crate' = crate)
               entries
             = n)
           crate_census
      && List.for_all
           (fun (crate, n) ->
             count_where
               (fun e ->
                 entry_keyword e = "await"
                 && (let crate', _, _, _, _, _, _, _, _ =
                       e
                     in
                     crate' = crate))
               entries
             = n)
           await_crate_census );
    ( "await following census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        following_census
      = 557
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e ->
                 entry_keyword e = "await"
                 && entry_form e = form
                 && Surface.await_following_of_form form
                    <> None)
               entries
             = n)
           following_census
      && List.for_all
           (fun e ->
             Surface.ends_with ".await" (entry_text e))
           await_entries );
    ( "receiver shape census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        receiver_shape_census
      = 557
      && List.for_all
           (fun (shape, n) ->
             count_where
               (fun e ->
                 Surface.receiver_shape_name
                   (Surface.receiver_shape
                      (await_receiver e))
                 = shape)
               await_entries
             = n)
           receiver_shape_census
      && count_where
           (fun e ->
             Surface.receiver_shape (await_receiver e)
             = Surface.Receiver_ident "rx")
           await_entries
         = 3 );
    ( "receiver root census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        receiver_root_census
      = 557
      && List.for_all
           (fun (root, n) ->
             count_where
               (fun e ->
                 Surface.receiver_root_name
                   (Surface.receiver_root
                      (await_receiver e))
                 = root)
               await_entries
             = n)
           receiver_root_census );
    ( "final call name census",
      List.for_all
        (fun (name, n) ->
          count_where
            (fun e ->
              Surface.receiver_shape (await_receiver e)
              = Surface.Receiver_call name)
            await_entries
          = n)
        final_call_census
      && (let names =
            List.filter_map
              (fun e ->
                match
                  Surface.receiver_shape (await_receiver e)
                with
                | Surface.Receiver_call name -> Some name
                | _ -> None)
              await_entries
          in
          List.length (List.sort_uniq compare names) = 153) );
    ( "async block disposition census",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        async_form_census
      = 8
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e ->
                 entry_keyword e = "async_block"
                 && entry_form e = form)
               entries
             = n)
           async_form_census
      && List.for_all
           (fun e ->
             entry_keyword e <> "async_block"
             ||
             let block =
               Surface.parse_async_block
                 ~form:(entry_form e) (entry_text e)
             in
             block.Surface.ab_disposition <> None
             && block.Surface.ab_move
                = (block.Surface.ab_disposition
                   = Some Surface.Async_spawned)
             && block.Surface.ab_body <> "")
           entries );
    ( "unsafe block census and classifier agreement",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        unsafe_form_census
      = 4
      && List.for_all
           (fun (form, n) ->
             count_where
               (fun e ->
                 entry_keyword e = "unsafe"
                 && entry_form e = form)
               entries
             = n)
           unsafe_form_census
      && List.for_all
           (fun (crate, file, _, _, _, _, kw, form, text) ->
             kw <> "unsafe"
             || (crate = "state"
                 && file = "src/nfs_migration.rs"
                 && Surface.unsafe_class_name
                      (Surface.parse_unsafe_block text)
                        .Surface.ub_class
                    = form))
           entries );
    ( "nesting: effects inside async and unsafe blocks",
      let async_texts =
        List.filter_map
          (fun e ->
            if entry_keyword e = "async_block" then
              Some (entry_text e)
            else None)
          entries
      in
      let unsafe_texts =
        List.filter_map
          (fun e ->
            if entry_keyword e = "unsafe" then
              Some (entry_text e)
            else None)
          entries
      in
      List.fold_left
        (fun acc text -> acc + count_substr ".await" text)
        0 async_texts
      = 18
      && List.fold_left
           (fun acc text ->
             acc + count_substr "unsafe {" text)
           0 async_texts
         = 4
      && List.fold_left
           (fun acc text -> acc + count_substr ".await" text)
           0 unsafe_texts
         = 0 );
    ( "question overlap and busiest body",
      count_where
        (fun e -> entry_form e = "question")
        await_entries
      = 363
      && List.fold_left
           (fun acc (_, _, _, _, _, _, _, _, counts) ->
             acc + Body.count_of counts "question")
           0 all_bodies
         = 961
      && List.fold_left
           (fun acc (_, _, _, _, _, _, _, _, counts) ->
             max acc (Body.count_of counts "await"))
           0 all_bodies
         = 17 ) ]

let check_count = List.length checks
