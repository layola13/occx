(* par553: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   routes/session/{sidebar,permission,form}.tsx,
   feature-plugins/system/diff-viewer{,-file-tree,-file-menu,
   -image}.tsx + diff-viewer-file-tree-utils.ts,
   component/{patch-diff,todo-item,
   dialog-workspace-file-changes}.tsx,
   util/{diff,form,permission,todo,session,usage-limits,
   connected-provider,tool-display}.ts, ui/file-path.tsx,
   mini/{form,permission,prompt,session,variant,catalog,
   scrollback}.shared.ts, mini/{footer.form,footer.permission,
   footer.width,mono,splash,verbosity,turn-summary}.ts(x),
   core/src/session/diff.ts).

   No provable 1:1 gap found in this lane: the areas above were
   rechecked item by item and matched (TS/cli-rs divergences
   already settled by earlier lanes, e.g. empty-vendor
   limitScope and the empty form placeholder, were left as
   they stand).  This test pins edge semantics probed in this
   lane that earlier lines did not pin; zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par553: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line needle lines = List.exists (fun line -> contains line needle) lines

(* --- sidebar: mcp bad counts failed + needs_auth (mcp.tsx),
       labels Sign in / Connecting / Error; todo remaining
       counts pending + in_progress only (todo.tsx) --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~mcp:
        [
          { Tui_sidebar.name = "a"; status = Tui_sidebar.Needs_auth };
          { Tui_sidebar.name = "b"; status = Tui_sidebar.Failed };
          { Tui_sidebar.name = "c"; status = Tui_sidebar.Pending_mcp };
        ]
      ~mcp_open:false
      ~todos:
        [
          { Tui_sidebar.content = "one"; status = Tui_sidebar.Pending };
          { Tui_sidebar.content = "two"; status = Tui_sidebar.In_progress };
          { Tui_sidebar.content = "three"; status = Tui_sidebar.Cancelled };
        ]
      ~todo_open:false ()
  in
  let mcp = Tui_sidebar.mcp_section ~width:42 sidebar in
  check "mcp collapsed summary counts needs_auth"
    (any_line "(0 active, 2 errors)" mcp);
  check "mcp rows hidden past two when closed"
    (not (any_line "Sign in" mcp));
  let sidebar = { sidebar with mcp_open = true; todo_open = true } in
  let mcp = Tui_sidebar.mcp_section ~width:42 sidebar in
  check "mcp labels" (any_line "Sign in" mcp && any_line "Connecting" mcp
                      && any_line "Error" mcp);
  let sidebar = { sidebar with todo_open = false } in
  let todo = Tui_sidebar.todo_section ~width:42 sidebar in
  check "todo remaining excludes cancelled"
    (any_line "(2 remaining)" todo);
  (* context section: tokens/percent/cost rows together
     (context.tsx), hidden with neither usage nor cost *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~tokens:12345
      ~percent:42 ~cost:1.5 ()
  in
  let context = Tui_sidebar.context_section ~width:42 sidebar in
  check "context rows"
    (any_line "12,345 tokens" context && any_line "42% used" context
     && any_line "$1.50 spent" context);
  let sidebar = Tui_sidebar.create_sidebar ~color_enabled:false () in
  check "context hidden empty"
    (Tui_sidebar.context_section ~width:42 sidebar = [])

(* --- diff: file tree empty segments, duplicate names,
       row status fallbacks (diff-viewer-file-tree-utils.ts,
       diff-viewer-file-tree.tsx fileTreeRowStatus) --- *)

let () =
  let file name status : Tui_feature.diff_file =
    { file = name; patch = ""; additions = 1; deletions = 0; status }
  in
  let files =
    [ file "a//b.ml" "modified"; file "/a/c.ml" "weird"; file "" "added" ]
  in
  let tree = Tui_feature.build_file_tree files in
  let rows = Tui_feature.flatten_file_tree tree in
  let names = List.map (fun (r : Tui_feature.tree_row) -> r.row_name) rows in
  check "tree empty segments dropped" (names = [ "a"; "b.ml"; "c.ml" ]);
  check "ordered indexes skip empty file"
    (Tui_feature.ordered_patch_file_indexes rows = [ 0; 1 ]);
  let row index : Tui_feature.tree_row =
    {
      row_id = 0;
      row_depth = 0;
      row_kind = `File;
      row_name = "x";
      row_file_index = index;
    }
  in
  check "row status unknown is ?"
    (Tui_feature.tree_row_status files (row (Some 1)) ~reviewed:false = "?");
  check "row status reviewed overrides"
    (Tui_feature.tree_row_status files (row (Some 1)) ~reviewed:true = "✓");
  check "row status out of range empty"
    (Tui_feature.tree_row_status files (row (Some 9)) ~reviewed:true = "");
  check "row status directory empty"
    (Tui_feature.tree_row_status files (row None) ~reviewed:true = "")

(* --- diff: splitAddedPatch marker-only count 0, and
       splitPatchHunks row counting over junk/context/
       no-newline lines (util/diff.ts) --- *)

let () =
  check "added patch marker only"
    (Tui_util.split_added_patch
       "@@ -0,0 +1,0 @@\n\\ No newline at end of file" 128
     = Some []);
  let patch =
    "@@ -1 +1 @@\n a\n@@ -5 +5 @@\njunk\n b\n\\ No newline at end of \
     file\n+c\n-d\n"
  in
  match Tui_util.split_patch_hunks patch with
  | [ first; second ] ->
      check "hunk headers"
        (first.hunk_header = Some "@@ -1 +1 @@"
         && second.hunk_header = Some "@@ -5 +5 @@");
      check "hunk rows junk context marker run" (second.hunk_rows = Some 3)
  | _ -> check "two hunks" false

(* --- mini/form: review of [""] reads not answered
       (footer.form.tsx formDisplay || "(not answered)"),
       session review empty multiselect reads (none)
       (form.tsx), number placeholder range (form.tsx) --- *)

let () =
  let field =
    Form_present.make_field ~key:"m" ~title:"Tags" ~custom:true
      ~default:(Json.Array [ Json.String "" ])
      ~options:[ ("a", "A", None) ] "multiselect"
  in
  let other = Form_present.make_field ~key:"o" ~title:"Other" "string" in
  let view = Form_present.create_view ~title:"Ask" ~fields:[ field; other ] in
  let view = { view with tab = 2 } in
  let lines = Mini_live.form_view_lines ~width:80 ~height:24 ~mono:false view in
  check "mini review empty-string multi not answered"
    (any_line "Tags: (not answered)" lines);
  let field =
    Form_present.make_field ~key:"m" ~title:"Tags"
      ~default:(Json.Array [])
      ~options:[ ("a", "A", None) ] "multiselect"
  in
  let view = Form_present.create_view ~title:"Ask" ~fields:[ field ] in
  check "session review empty multi none"
    (Form_present.display_value view field = "(none)");
  let number =
    Form_present.make_field ~key:"n" ~title:"N" ~minimum:1.5 ~maximum:2.
      "number"
  in
  check "number placeholder range"
    (Form_present.placeholder number = "1.5-2");
  let number =
    Form_present.make_field ~key:"n" ~title:"N" ~maximum:0.25 "integer"
  in
  check "number placeholder at most"
    (Form_present.placeholder number = "at most 0.25")

(* --- mini/permission: shift skips Always when save is empty
       (footer.permission.tsx opts filter + permissionShift
       indexOf fallthrough), always lines (util/permission.ts) --- *)

let () =
  let request =
    Permission.make_request ~session_id:"ses_1" ~action:"shell"
      ~resources:[] ()
  in
  let footer = Mini_service.permission_create request in
  check "no save no always"
    (not footer.can_always
     && (Mini_service.permission_shift footer 1).selected
        = Mini_service.Reject_option);
  let stale = { footer with selected = Mini_service.Always_option } in
  check "shift from stale always"
    ((Mini_service.permission_shift stale (-1)).selected
     = Mini_service.Reject_option
     && (Mini_service.permission_shift stale 1).selected
        = Mini_service.Reject_option);
  check "always lines star"
    (Mini_service.permission_always_lines ~action:"shell" ~save:[ "*" ]
     = [ "This will always allow shell for this project." ]);
  check "always lines empty save"
    (Mini_service.permission_always_lines ~action:"shell" ~save:[]
     = [ "This will always allow the following patterns for this project." ]);
  check "always lines patterns"
    (Mini_service.permission_always_lines ~action:"shell"
       ~save:[ "ls *"; "*" ]
     = [
         "This will always allow the following patterns for this project.";
         "- ls *";
         "- *";
       ])

let () = print_endline "test_par553 ok"
