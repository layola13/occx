(* par541: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   mini/footer.width.ts footerStatuslinePolicy,
   mini/footer.view.tsx cost/agentStatus, feature-plugins/
   sidebar/{mcp,todo}.tsx, feature-plugins/system/
   diff-viewer-file-tree-utils.ts, util/form.ts formSelected/
   formRows/formCustom).

   Gap fixed: the mini statusline policy admitted empty-string
   agent/cost/provider/spinner and empty expanded forms as
   groups.  footer.width.ts truthiness-checks each of them
   (cost() is "" before any spend, agentStatus can be ""), so
   they admit no group; an empty group still spent its " · "
   separator and, as a stage, could stop later stages from
   fitting. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par541: " ^ name)

let action key label expanded =
  {
    Mini.action_key = key;
    action_label = label;
    action_expanded = expanded;
  }

let policy_text groups = Mini.statusline_text ~mono:false groups

(* --- mini statusline: empty strings admit no group --- *)

let () =
  (* empty cost/agent/provider/spinner: no separator spent *)
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false
      ~status:("esc stop", None) ~model:("Big Pickle", None) ~agent:""
      ~cost:"" ~provider:"" ~spinner:"" ()
  in
  check "empty statusline groups skipped"
    (policy_text groups = "esc stop \u{b7} Big Pickle");
  (* the empty agent stage must not block the menu stage:
     at width 30 the menu fits only without a phantom group *)
  let groups =
    Mini.footer_statusline_policy ~width:30 ~mono:false
      ~status:("esc stop", None) ~agent:""
      ~menu:(action "ctrl+p" "menu" None) ()
  in
  check "empty agent does not block menu"
    (policy_text groups = "esc stop \u{b7} ctrl+p menu");
  (* empty expanded forms never replace the compact ones *)
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false
      ~status:("esc stop", Some "")
      ~work:[ (Mini.Group_subagents, action "\u{2193}" "1 sub" (Some "")) ]
      ()
  in
  check "empty expanded forms skipped"
    (policy_text groups = "esc stop \u{b7} \u{2193} 1 sub");
  (* nonempty values still admitted (control) *)
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false
      ~status:("esc stop", Some "esc interrupt") ~agent:"Build"
      ~cost:"$0.50" ~provider:"OpenCode" ~spinner:"\u{25aa}" ()
  in
  check "nonempty statusline groups kept"
    (policy_text groups
     = "\u{25aa} esc interrupt \u{b7} Build \u{b7} OpenCode \u{b7} $0.50")

(* --- sidebar: mcp summary vs todo summary asymmetry --- *)

let () =
  let strip text =
    (* drop ANSI escapes for substring checks *)
    let buf = Buffer.create (String.length text) in
    let rec go i =
      if i < String.length text then
        if text.[i] = '\027' then
          let rec skip j =
            if j < String.length text && text.[j] <> 'm' then skip (j + 1)
            else j + 1
          in
          go (skip i)
        else (
          Buffer.add_char buf text.[i];
          go (i + 1))
    in
    go 0;
    Buffer.contents buf
  in
  let contains hay needle =
    let rec go i =
      i + String.length needle <= String.length hay
      && (String.sub hay i (String.length needle) = needle || go (i + 1))
    in
    go 0
  in
  let mcp =
    [
      { Tui_sidebar.name = "a"; status = Tui_sidebar.Connected };
      { Tui_sidebar.name = "b"; status = Tui_sidebar.Failed };
    ]
  in
  (* mcp.tsx: the "(N active, M errors)" summary shows whenever
     the fold is closed, even with <= 2 servers (rows still show);
     todo.tsx: "(N remaining)" needs > 2 items and closed *)
  let closed =
    Tui_sidebar.create_sidebar ~color_enabled:false ~mcp ~mcp_open:false
      ~todos:
        [
          { Tui_sidebar.content = "one"; status = Tui_sidebar.Pending };
          { Tui_sidebar.content = "two"; status = Tui_sidebar.Completed };
        ]
      ~todo_open:false ()
  in
  let mcp_lines =
    Tui_sidebar.mcp_section ~width:42 closed |> List.map strip
    |> String.concat "\n"
  in
  check "mcp summary shows closed with two servers"
    (contains mcp_lines "(1 active, 1 error)");
  check "mcp rows still show closed with two servers"
    (contains mcp_lines "Connected" && contains mcp_lines "Error");
  let todo_lines =
    Tui_sidebar.todo_section ~width:42 closed |> List.map strip
    |> String.concat "\n"
  in
  check "todo summary hidden with two items"
    (not (contains todo_lines "remaining"));
  check "todo rows show with two items" (contains todo_lines "one")

(* --- diff: file-tree navigation edges --- *)

let () =
  check "show file tree needs files"
    (Tui_feature.show_file_tree true 1
     && not (Tui_feature.show_file_tree true 0)
     && not (Tui_feature.show_file_tree false 3));
  (* movePatchFileIndex: unknown current goes to the first,
     offsets clamp at both ends, empty stays undefined *)
  check "move patch index clamps"
    (Tui_feature.move_patch_file_index [ 2; 5; 9 ] (Some 5) 10 = Some 9
     && Tui_feature.move_patch_file_index [ 2; 5; 9 ] (Some 5) (-10)
        = Some 2
     && Tui_feature.move_patch_file_index [ 2; 5; 9 ] (Some 7) 1 = Some 2
     && Tui_feature.move_patch_file_index [ 2; 5; 9 ] None 1 = Some 2
     && Tui_feature.move_patch_file_index [] (Some 1) 1 = None);
  check "single patch index precedence"
    (Tui_feature.single_patch_file_index (Some 1) (Some 2) (Some 3) = Some 1
     && Tui_feature.single_patch_file_index None (Some 2) (Some 3) = Some 2
     && Tui_feature.single_patch_file_index None None (Some 3) = Some 3
     && Tui_feature.single_patch_file_index None None None = None)

(* --- form: formSelected / formRows / formCustom edges --- *)

let () =
  let module S = Mini_service in
  let option value : S.form_option = { S.value; label = value; description = None } in
  let string_field custom =
    S.form_field ~key:"k" ~options:[ option "a"; option "b" ] ~custom
      S.F_string
  in
  (* a custom string answer selects the custom row (rows.length);
     without custom it falls back to row 0 *)
  check "form selected custom row"
    (S.form_selected (Some (string_field true)) (Some (S.Str "mine")) = 2
     && S.form_selected (Some (string_field false)) (Some (S.Str "mine")) = 0
     && S.form_selected (Some (string_field true)) (Some (S.Str "b")) = 1
     && S.form_selected (Some (string_field true)) None = 0
     && S.form_selected None (Some (S.Str "a")) = 0);
  (* boolean rows are Yes/No; a boolean answer selects by value *)
  let bool_field = S.form_field ~key:"k" S.F_boolean in
  check "form boolean rows"
    (List.map (fun (row : S.form_row) -> row.label) (S.form_rows (Some bool_field))
     = [ "Yes"; "No" ]
     && S.form_selected (Some bool_field) (Some (S.Bool false)) = 1);
  (* formCustom: string needs options, multiselect does not *)
  let plain_string = S.form_field ~key:"k" ~custom:true S.F_string in
  let multi = S.form_field ~key:"k" ~custom:true S.F_multiselect in
  check "form custom gates"
    (not (S.form_custom (Some plain_string))
     && S.form_custom (Some multi)
     && not (S.form_custom None))
