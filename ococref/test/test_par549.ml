(* par549: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   feature-plugins/system/diff-viewer{,-file-tree,-file-menu,
   -image}.tsx + diff-viewer-file-tree-utils.ts, util/{diff,
   form,permission,session,todo,usage-limits,
   connected-provider}.ts, mini/{form,permission,prompt,
   session,variant}.shared.ts, mini/{footer.form,
   footer.permission,mono,splash,verbosity}.tsx/ts,
   routes/session/form.tsx, cli-rs routes/session/form.rs
   custom_picked).

   Gap fixed: the session form's custom-row checkbox gated on
   the answer containing the custom input, so a multiselect
   default of [""] checked the custom row while its input was
   still empty.  form.tsx customChecked is customPicked() ||
   (multi && other() && editing) and customPicked is false for
   an empty input (form.rs custom_picked likewise); the
   empty-string answer checks only its own extra row.  The
   paint now reads Form_present.custom_picked, the same
   predicate select_option_at already used. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par549: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line needle lines = List.exists (fun line -> contains line needle) lines

(* --- form: custom checkbox vs empty-string default --- *)

let form_state () =
  let session = Session.create_new ~title:"Root" () in
  Session.add_user session "hi";
  let tui = Tui.create ~color_enabled:false session in
  Tui_app.create ~width:120 ~height:36 tui

let multi_field ?default () =
  Form_present.make_field ~key:"m" ~title:"Tags" ~custom:true ?default
    ~options:[ ("a", "A", None); ("b", "B", None) ]
    "multiselect"

let form_lines state view =
  Tui_app.form_lines ~color:false ~height:36 ~width:100 state view

let () =
  let state = form_state () in
  (* default [""]: the extra row for "" is checked, the custom
     row (empty input) is not *)
  let view =
    Form_present.create_view ~title:"Ask"
      ~fields:[ multi_field ~default:(Json.Array [ Json.String "" ]) () ]
  in
  let lines = form_lines state view in
  check "empty default extra row checked"
    (any_line "[✓]" lines);
  check "custom row unchecked on empty input"
    (any_line "[ ] Type your own answer" lines);
  check "custom_picked empty input"
    (not (Form_present.custom_picked view (multi_field ())));
  (* a non-empty custom answer checks the custom row *)
  let view =
    Form_present.create_view ~title:"Ask"
      ~fields:
        [ multi_field ~default:(Json.Array [ Json.String "mine" ]) () ]
  in
  let view = Form_present.set_custom view "m" "mine" in
  let lines = form_lines state view in
  check "custom row checked on picked input"
    (any_line "[✓] mine" lines);
  (* editing on the custom row checks it even before typing *)
  let view =
    Form_present.create_view ~title:"Ask" ~fields:[ multi_field () ]
  in
  let rows = Form_present.rows_of view (multi_field ()) in
  let view =
    { view with editing = true; selected = List.length rows }
  in
  let lines = form_lines state view in
  check "custom edit checks box"
    (any_line "[✓]" lines
    && not (any_line "[ ] Type your own answer" lines))

(* --- sidebar: mcp summary shows closed at any count, todo
       summary only past two (mcp.tsx vs todo.tsx) --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~mcp:
        [
          { Tui_sidebar.name = "a"; status = Tui_sidebar.Connected };
          { Tui_sidebar.name = "b"; status = Tui_sidebar.Failed };
        ]
      ~mcp_open:false
      ~todos:
        [
          { Tui_sidebar.content = "one"; status = Tui_sidebar.Pending };
          { Tui_sidebar.content = "two"; status = Tui_sidebar.Pending };
        ]
      ~todo_open:false ()
  in
  let mcp = Tui_sidebar.mcp_section ~width:42 sidebar in
  check "mcp summary closed with two" (any_line "(1 active, 1 error)" mcp);
  check "mcp rows still show with two" (any_line "Connected" mcp);
  let todo = Tui_sidebar.todo_section ~width:42 sidebar in
  check "todo no summary with two"
    (not (any_line "remaining" todo));
  check "todo rows show with two" (any_line "one" todo)

(* --- diff: collapsed chain expansion keys on the chain head
       (flattenFileTree expanded.has(node.id)) --- *)

let () =
  let file name : Tui_feature.diff_file =
    { file = name; patch = ""; additions = 1; deletions = 0; status = "modified" }
  in
  let tree =
    Tui_feature.build_file_tree [ file "a/b/c/x.ml"; file "a/b/c/y.ml" ]
  in
  let names rows =
    List.map (fun (row : Tui_feature.tree_row) -> row.row_name) rows
  in
  check "chain collapses"
    (names (Tui_feature.flatten_file_tree ~expanded:[] tree)
    = [ "a/b/c" ]);
  (* expanding an intermediate node alone does not open the
     chain: only the head id counts *)
  let intermediate =
    Array.to_list tree.nodes
    |> List.find (fun (node : Tui_feature.tree_node) -> node.name = "b")
  in
  check "intermediate expansion ignored"
    (names
       (Tui_feature.flatten_file_tree ~expanded:[ intermediate.id ] tree)
    = [ "a/b/c" ]);
  let head =
    Array.to_list tree.nodes
    |> List.find (fun (node : Tui_feature.tree_node) -> node.name = "a")
  in
  check "head expansion opens"
    (names (Tui_feature.flatten_file_tree ~expanded:[ head.id ] tree)
    = [ "a/b/c"; "x.ml"; "y.ml" ]);
  (* movePatchFileIndex: unknown current lands on the first *)
  check "move unknown current"
    (Tui_feature.move_patch_file_index [ 2; 5; 9 ] (Some 7) 1 = Some 2);
  check "move clamps at end"
    (Tui_feature.move_patch_file_index [ 2; 5; 9 ] (Some 9) 1 = Some 9)

(* --- mini: form review empty multiselect reads not answered
       (footer.form.tsx formDisplay || "(not answered)"), and
       permission escape from always returns to always --- *)

let () =
  let field = multi_field ~default:(Json.Array []) () in
  let other =
    Form_present.make_field ~key:"o" ~title:"Other" "string"
  in
  let view =
    Form_present.create_view ~title:"Ask" ~fields:[ field; other ]
  in
  let view = { view with tab = 2 } in
  let lines =
    Mini_live.form_view_lines ~width:80 ~height:24 ~mono:false view
  in
  check "mini review empty multi not answered"
    (any_line "Tags: (not answered)" lines);
  let request =
    Permission.make_request ~session_id:"ses_1" ~action:"shell"
      ~resources:[] ()
  in
  let footer = Mini_service.permission_create request in
  let footer, _ =
    Mini_service.permission_run footer Mini_service.Always_option
  in
  let footer = Mini_service.permission_escape footer in
  check "permission escape from always"
    (footer.stage = Mini_service.Permission
    && footer.selected = Mini_service.Always_option);
  let footer = Mini_service.permission_escape footer in
  check "permission escape to reject"
    (footer.stage = Mini_service.Reject_stage
    && footer.selected = Mini_service.Reject_option)

let () = print_endline "test_par549 ok"
