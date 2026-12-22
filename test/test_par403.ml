(* par403: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (tui model-preference.ts, ui/dialog-select.tsx
   moveSection, util/persistence.ts writeJsonAtomic, read as
   text only; par399 and earlier lines not repeated).

   Gaps fixed:
   - model.json document preservation: decodeModelPreference
     spreads the parsed document and update writes
     {...current, ...patch} compactly, so unknown root fields
     survive, known fields keep their file position, duplicate
     keys keep first position/last value, array-index keys sort
     first, numbers re-spell JS-style (1e999 -> null), and
     saveVariant appends a new key / keeps an existing key's
     position. The replica dropped unknown fields, always wrote
     recent/favorite/variant pretty-printed, read the first
     duplicate, and prepended the saved variant. Its save also
     mkdir'd one level where writeText mkdirs recursively.
   - moveSection current section: findIndex compares section
     names with selected()?.category itself, so an
     uncategorized row matches no section (section -1), not
     even the unnamed "" group it renders under. The replica
     mapped None to "" and jumped from that group instead. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par403: " ^ name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let write_file path text =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel text)

let model provider_id model_id : Model_preference.model =
  { provider_id; model_id }

let () =
  let dir = Filename.temp_file "par403" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let path = Filename.concat dir "model.json" in
  (* unknown fields, key order, duplicates, JS number spelling *)
  write_file path
    {|{"variant":{"p/b":"low","p/a":"high","p/b":"max"},"future":{"x":1e2,"x":3,"2":"two","10":"ten","1":"one"},"recent":[],"big":1e999,"recent":[{"providerID":"p","modelID":"a","extra":true},{"providerID":"","modelID":"bad"}]}|};
  let pref = Model_preference.load ~path () in
  check "duplicate variant last value, first position"
    (pref.variant = [ ("p/b", "max"); ("p/a", "high") ]);
  check "duplicate recent last wins, extra item fields dropped"
    (pref.recent = [ model "p" "a" ]);
  check "resolve variant reads last duplicate"
    (Model_preference.resolve_variant pref (model "p" "b") = Some "max");
  Model_preference.add_recent ~path (model "p" "c");
  check "save preserves document, compact, JS key/number order"
    (read_file path
     = {|{"variant":{"p/b":"max","p/a":"high"},"future":{"1":"one","2":"two","10":"ten","x":3},"recent":[{"providerID":"p","modelID":"c"},{"providerID":"p","modelID":"a"}],"big":null,"favorite":[]}|});
  (* saveVariant: existing key keeps position, new key appends *)
  Model_preference.save_variant ~path (model "p" "a") (Some "low");
  check "existing variant key keeps position"
    (let text = read_file path in
     let at needle =
       let rec go i =
         if i + String.length needle > String.length text then -1
         else if String.sub text i (String.length needle) = needle then i
         else go (i + 1)
       in
       go 0
     in
     at {|"p/b":"max"|} < at {|"p/a":"low"|});
  Model_preference.save_variant ~path (model "p" "z") None;
  let pref = Model_preference.load ~path () in
  check "new variant key appends, explicit default stored"
    (pref.variant = [ ("p/b", "max"); ("p/a", "low"); ("p/z", "default") ]);
  check "explicit default resolves to None"
    (Model_preference.resolve_variant pref (model "p" "z") = None);
  (* array-index variant keys sort first on write, as JS objects do *)
  write_file path {|{"variant":{"p/a":"high","2":"two","10":"ten"}}|};
  Model_preference.set_favorite ~path (model "p" "a") true;
  check "array-index keys first ascending"
    (read_file path
     = {|{"variant":{"2":"two","10":"ten","p/a":"high"},"recent":[],"favorite":[{"providerID":"p","modelID":"a"}]}|});
  (* a non-object document decodes empty, like isRecord failing *)
  write_file path {|["recent"]|};
  let pref = Model_preference.load ~path () in
  check "non-object document empty"
    (pref.recent = [] && pref.favorite = [] && pref.variant = []);
  Model_preference.add_recent ~path (model "p" "a");
  check "fresh document order recent/favorite/variant, compact"
    (read_file path
     = {|{"recent":[{"providerID":"p","modelID":"a"}],"favorite":[],"variant":{}}|});
  (* recursive mkdir on save *)
  let nested =
    Filename.concat (Filename.concat (Filename.concat dir "a") "b")
      "model.json"
  in
  Model_preference.add_recent ~path:nested (model "p" "a");
  check "save creates parent directories" (Sys.file_exists nested);
  (* moveSection: uncategorized selected row is section -1 *)
  let item value category =
    Tui_dialog.make_item ~value ~title:value ?category ()
  in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Agent ~title:"t"
      ~title_placeholder:"Search" ~section_navigation:true
      [
        item "u1" None;
        item "u2" (Some "");
        item "a1" (Some "A");
        item "b1" (Some "B");
      ]
  in
  (* visible order groups "" (u1,u2), then A, then B *)
  check "grouped visible order"
    (List.map
       (fun (entry : Tui_dialog.item) -> entry.value)
       (Tui_dialog.visible_options dialog)
     = [ "u1"; "u2"; "a1"; "b1" ]);
  let at selected = { dialog with Tui_dialog.selected } in
  check "uncategorized alt+down lands on first section"
    ((Tui_dialog.move_section (at 0) 1).selected = 0);
  (* (-1 - 1 + sections) % sections: the second-to-last section *)
  check "uncategorized alt+up lands on second-to-last section"
    ((Tui_dialog.move_section (at 0) (-1)).selected = 2);
  check "explicit empty category alt+down lands on A"
    ((Tui_dialog.move_section (at 1) 1).selected = 2);
  check "explicit empty category alt+up wraps to B"
    ((Tui_dialog.move_section (at 1) (-1)).selected = 3);
  check "named category alt+down wraps to unnamed section"
    ((Tui_dialog.move_section (at 3) 1).selected = 0);
  print_endline "par403 ok"
