(* par462: composer/home rescan vs opencode v2.6.6
   (component/prompt/autocomplete.tsx options memo + scoreFn,
   prompt/frecency.tsx, cli-rs prompt/autocomplete/mod.rs
   rank/reference_items).

   Gap fixed: par322 made the fuzzysort scoreFn scale a
   reference alias by 1 + frecency, reading the alias name as
   the option's path. In the original that path is not on the
   option: referenceAliases builds {display, kind, isDirectory,
   description, onSelect} with no path field -- the name is the
   inserted part's path, which insertPart hands to
   updateFrecency on a pick. The scoreFn's frecency factor
   reads obj.path, and no ranked (non-file) option carries one:
   skills, reference aliases, agents and commands are all built
   without it, while file options that do carry a path are
   appended pre-ranked and never fuzzied. Rust rank() is the
   same: item.path is None for every ranked item
   (reference_items sets visit, not path). So frecency.jsonl
   is written on picks and loaded on mount, but never reorders
   the @ list; ococ let a much-picked alias jump ahead of an
   exact match. The store load/bump/record behavior is
   unchanged, only the ranking factor is gone. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par462: " ^ name)

let reference name =
  Tui_input.completion_option ~kind:Tui_input.OReference
    ~display:("@" ^ name) ~is_directory:true name

let skill name =
  Tui_input.completion_option ~kind:Tui_input.OSkill ~display:("@" ^ name)
    name

let agent name =
  Tui_input.completion_option ~kind:Tui_input.OAgent ~display:("@" ^ name)
    name

let values state =
  match state.Tui_input.autocomplete with
  | Some ac ->
      List.map (fun (o : Tui_input.completion_option) -> o.value) ac.options
  | None -> []

let () =
  let now_ms = Unix.gettimeofday () *. 1000. in
  let picked name frequency =
    (Filename.concat (Sys.getcwd ()) name, frequency, now_ms)
  in
  (* a heavily, recently picked alias does not jump its
     equally-matching sibling, however full frecency.jsonl is
     (an exact alias query lists only that alias, so the query
     stops short of it; equal scores would tie-break by heap
     order, so the siblings differ in length) *)
  let candidates =
    {
      Tui_input.no_candidates with
      references = [ reference "docs"; reference "docs-b" ];
      frecency = [ picked "docs-b" 10000. ];
    }
  in
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@doc") candidates
  in
  check "picked alias does not jump its sibling"
    (values state = [ "docs"; "docs-b" ]);
  (* same for skills and agents: no ranked option carries a
     path, so none of them can be frecency-boosted *)
  let candidates =
    {
      Tui_input.no_candidates with
      skills = [ skill "alpha"; skill "alpha-b" ];
      agents = [ agent "beta"; agent "beta-b" ];
      frecency = [ picked "alpha-b" 10000.; picked "beta-b" 10000. ];
    }
  in
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@alph") candidates
  in
  check "picked skill does not jump its sibling"
    (values state = [ "alpha"; "alpha-b" ]);
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@bet") candidates
  in
  check "picked agent does not jump its sibling"
    (values state = [ "beta"; "beta-b" ]);
  (* the prefix doubling the scoreFn does apply still ranks an
     exact match first from either input order *)
  let ranked =
    Tui_input.filter_options Tui_input.Reference "docs"
      [ reference "docs-b"; reference "docs" ]
    |> List.map (fun (o : Tui_input.completion_option) -> o.value)
  in
  check "exact match first from reversed input" (ranked = [ "docs"; "docs-b" ]);
  (* empty query: skills, references, agents, then the
     pre-ranked files, in candidate order, frecency or not *)
  let candidates =
    {
      Tui_input.no_candidates with
      skills = [ skill "alpha" ];
      references = [ reference "docs-b"; reference "docs-a" ];
      agents = [ agent "beta" ];
      files =
        [
          Tui_input.completion_option ~kind:Tui_input.OFile
            ~display:"docs.md" "docs.md";
        ];
      frecency = [ picked "docs-a" 10000.; picked "docs.md" 10000. ];
    }
  in
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@") candidates
  in
  check "empty query keeps candidate order"
    (values state = [ "alpha"; "docs-b"; "docs-a"; "beta"; "docs.md" ]);
  (* with a query the file rows still follow the fuzzied
     non-files untouched *)
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@doc") candidates
  in
  check "files follow non-files untouched"
    (values state = [ "docs-a"; "docs-b"; "docs.md" ]);
  print_endline "test_par462 ok"
