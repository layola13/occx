(* par497: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only: cli-rs frame/mod.rs reload,
   TS routes/session/form.tsx fields memo, feature-plugins/
   system/diff-viewer-file-tree-utils.ts, mini/form.shared.ts
   + prompt.shared.ts).

   Divergence fixed: layout.json widths read through
   Value::as_u64 (frame/mod.rs:290 `value.get(key).and_then(
   Value::as_u64).map(|width| width as u16)`). serde_json
   parses an integer past u64::MAX as f64, so as_u64 is None
   and no width is stored. ococ's digit-reduce fallback
   accepted any 20-digit integer, so a hand-edited
   sidebarWidth of 99999999999999999999 (or u64::MAX+1)
   wrapped mod 65536 into a real sidebar width instead of
   falling back to the default; the same applied to
   verticalTabsWidth and paneWidth (whose fallback to
   terminalWidth then also never fired).

   Pinned, already matching: form.tsx fields memo (a when
   condition on an unanswered/inactive/external key is false
   for both ops, hiding cascades; external always shows),
   diff movePatchFileIndex (unknown current goes to the
   first index, movement clamps, empty is undefined), mini
   formSingle (multiselect is not single) and formMove wrap. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par497: " ^ name)

let layout_json text =
  match Json.parse text with
  | Ok json -> Tui_sidebar.layout_of_json (Some json)
  | Error _ -> failwith "par497: fixture parse"

let () =
  (* --- layout.json width as_u64 boundary --- *)
  let stored = layout_json {|{"sidebarWidth":18446744073709551615}|} in
  check "u64 max wraps u16" (stored.sidebar_stored_width = Some 65535);
  let stored = layout_json {|{"sidebarWidth":18446744073709551616}|} in
  check "u64 max+1 is no width" (stored.sidebar_stored_width = None);
  let stored = layout_json {|{"sidebarWidth":99999999999999999999}|} in
  check "20-digit past u64 is no width" (stored.sidebar_stored_width = None);
  let stored =
    layout_json
      {|{"verticalTabsWidth":99999999999999999999,"paneWidth":18446744073709551616,"terminalWidth":50}|}
  in
  check "tabs width past u64 is no width"
    (stored.vertical_tabs_width = None);
  check "pane width past u64 falls back to terminalWidth"
    (stored.pane_stored_width = Some 50);
  let stored = layout_json {|{"sidebarWidth":9223372036854775808}|} in
  check "past i64 inside u64 still wraps"
    (stored.sidebar_stored_width = Some 0);
  (* --- form.tsx fields memo when cascade --- *)
  let module F = Form_present in
  let when_ key op value =
    [ { F.when_key = key; when_op = op; when_value = value } ]
  in
  let view =
    F.create_view ~title:"T"
      ~fields:
        [
          F.make_field ~key:"ext" ~url:"https://example.com" "external";
          F.make_field ~key:"a"
            ~when_:(when_ "ext" "neq" (Json.Bool true))
            "string";
          F.make_field ~key:"b"
            ~when_:(when_ "missing" "neq" (Json.String "x"))
            "string";
          F.make_field ~key:"c" ~default:(Json.String "y") "string";
          F.make_field ~key:"d"
            ~when_:(when_ "c" "neq" (Json.String "x"))
            "string";
          F.make_field ~key:"e"
            ~when_:(when_ "c" "eq" (Json.String "x"))
            "string";
        ]
  in
  let keys =
    List.map (fun (f : F.field) -> f.key) (F.active_fields view)
  in
  check "when on external/unanswered hides both ops, neq hit shows"
    (keys = [ "ext"; "c"; "d" ]);
  (* --- diff movePatchFileIndex --- *)
  let module D = Tui_feature in
  check "move empty" (D.move_patch_file_index [] (Some 1) 1 = None);
  check "move unknown current to first"
    (D.move_patch_file_index [ 3; 5; 7 ] (Some 4) (-1) = Some 3);
  check "move no current to first"
    (D.move_patch_file_index [ 3; 5; 7 ] None 1 = Some 3);
  check "move clamps at end"
    (D.move_patch_file_index [ 3; 5; 7 ] (Some 7) 1 = Some 7);
  check "move clamps at start"
    (D.move_patch_file_index [ 3; 5; 7 ] (Some 3) (-1) = Some 3);
  (* --- mini formSingle / formMove --- *)
  let module M = Mini_service in
  let multi_form =
    {
      M.id = "f1";
      session_id = "s1";
      fields =
        [
          M.form_field ~key:"m"
            ~options:
              [
                { M.value = "a"; label = "A"; description = None };
                { M.value = "b"; label = "B"; description = None };
              ]
            M.F_multiselect;
        ];
    }
  in
  check "mini lone multiselect is not single"
    (not (M.form_single multi_form));
  let state = M.form_create multi_form in
  let state = M.form_move state multi_form (-1) in
  check "mini formMove wraps to last row" (state.selected = 1);
  let state = M.form_move state multi_form 1 in
  check "mini formMove wraps to first row" (state.selected = 0);
  print_endline "par497 ok"
