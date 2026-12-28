(* par569: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   routes/session/{sidebar,form}.tsx, util/{diff,form,
   connected-provider,usage-limits,todo,session}.ts,
   feature-plugins/system/diff-viewer{,-file-tree,-file-menu,
   -image}.tsx + diff-viewer-file-tree-utils.ts,
   component/patch-diff.tsx, ui/layout.ts,
   mini/{form,variant,catalog,session,permission,prompt,
   scrollback}.shared.ts, mini/{footer.form,footer.width,mono,
   splash,verbosity,turn-summary}.ts(x), core session/diff.ts,
   and the original util/form + mini/form.shared tests).

   No provable 1:1 gap found in this lane: the areas above were
   rechecked item by item and matched (TS/cli-rs divergences
   settled by earlier lanes -- sidebar cache/subagents rows,
   tabs clamp preferred-vs-minimum, mono ballot-box table,
   splash title whitespace/truncate counting, form unknown-kind
   initial answers -- left as they stand).  This test pins edge
   semantics probed in this lane that earlier lines did not pin;
   zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par569: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line needle lines = List.exists (fun line -> contains line needle) lines

(* --- sidebar mcp/todo/context (mcp.tsx, todo.tsx, context.tsx):
       the MCP collapsed suffix shows whenever the section is
       closed, even at two servers where no fold arrow exists and
       the rows still show; the Todo suffix needs more than two,
       counts pending+in_progress only, and hides the rows; the
       Context section shows on cost alone, a percent without
       tokens never shows, and zero cost with no usage hides it
       --- *)

let () =
  let open Tui_sidebar in
  let mcp =
    create_sidebar ~color_enabled:false ~mcp_open:false
      ~mcp:
        [
          { name = "alpha"; status = Connected };
          { name = "beta"; status = Failed };
        ]
      ()
  in
  let lines = mcp_section ~width:42 mcp in
  check "mcp two closed suffix and rows"
    (any_line "(1 active, 1 error)" lines
     && any_line "alpha" lines && any_line "beta" lines
     && not (any_line "▼" (List.hd lines :: []))
     && not (any_line "▶" (List.hd lines :: [])));
  let todo content status = { content; status } in
  let two =
    create_sidebar ~color_enabled:false ~todo_open:false
      ~todos:[ todo "first" Pending; todo "second" Completed ]
      ()
  in
  let lines = todo_section ~width:42 two in
  check "todo two closed no suffix rows show"
    (not (any_line "remaining" lines)
     && any_line "first" lines && any_line "second" lines);
  let three =
    create_sidebar ~color_enabled:false ~todo_open:false
      ~todos:
        [
          todo "first" Pending;
          todo "second" In_progress;
          todo "third" Completed;
        ]
      ()
  in
  let lines = todo_section ~width:42 three in
  check "todo three closed remaining hides rows"
    (any_line "(2 remaining)" lines
     && not (any_line "first" lines)
     && not (any_line "third" lines));
  let cost_only =
    create_sidebar ~color_enabled:false ~percent:40 ~cost:1.5 ()
  in
  let lines = context_section ~width:42 cost_only in
  check "context cost only percent hidden"
    (any_line "Context" lines && any_line "$1.50 spent" lines
     && not (any_line "% used" lines)
     && not (any_line "tokens" lines));
  check "context empty hidden"
    (context_section ~width:42
       (create_sidebar ~color_enabled:false ~percent:40 ())
     = []);
  let usage =
    create_sidebar ~color_enabled:false ~tokens:12345 ~percent:7 ()
  in
  let lines = context_section ~width:42 usage in
  check "context tokens grouped percent"
    (any_line "12,345 tokens" lines && any_line "7% used" lines
     && not (any_line "spent" lines))

(* --- util/connected-provider.ts: a deprecated model, an
       unlisted provider, and the keyless opencode catalog never
       count; any integration connection does --- *)

let () =
  let connected = Tui_util.has_connected_provider in
  check "connected provider corners"
    (not
       (connected ~integration_connection_counts:[ 0 ]
          ~provider_ids:[ "anthropic" ]
          ~models:[ ("anthropic", Some "deprecated") ])
     && not
          (connected ~integration_connection_counts:[]
             ~provider_ids:[ "anthropic" ]
             ~models:[ ("openai", None) ])
     && not
          (connected ~integration_connection_counts:[]
             ~provider_ids:[ "opencode" ]
             ~models:[ ("opencode", None) ])
     && connected ~integration_connection_counts:[ 0; 2 ]
          ~provider_ids:[] ~models:[]
     && connected ~integration_connection_counts:[]
          ~provider_ids:[ "anthropic" ]
          ~models:[ ("anthropic", Some "active") ])

(* --- util/diff.ts splitAddedPatch: the no-newline marker rides
       only the last chunk, a count/body mismatch or a non-+ line
       refuses the split, and splitPatchHunks rows pair +/- runs
       by max(additions, deletions) with context rows counting
       one and the marker none --- *)

let () =
  (match
     Tui_util.split_added_patch
       "@@ -0,0 +1,3 @@\n+one\n+two\n+three\n\\ No newline at end of file"
       2
   with
   | Some [ first; second ] ->
       check "added patch marker last chunk only"
         (first.Tui_util.patch = "@@ -0,0 +1,2 @@\n+one\n+two"
          && second.Tui_util.patch
             = "@@ -0,0 +3,1 @@\n+three\n\\ No newline at end of file"
          && first.Tui_util.rows = 2 && second.Tui_util.rows = 1)
   | _ -> check "added patch marker last chunk only" false);
  check "added patch mismatch refused"
    (Tui_util.split_added_patch "@@ -0,0 +1,2 @@\n+one\n" 1 = None
     && Tui_util.split_added_patch "@@ -0,0 +1,2 @@\n+one\n two\n" 1
        = None
     && Tui_util.split_added_patch "@@ -1,2 +1,2 @@\n+one\n+two\n" 1
        = None);
  match
    Tui_util.split_patch_hunks
      "diff --git a/f b/f\n@@ -1,3 +1,2 @@\n ctx\n-a\n-b\n+c\n\
       \\ No newline at end of file\n@@ -5 +5 @@\n-x\n+y\n"
  with
  | [ first; second ] ->
      check "hunk rows pair runs"
        (first.Tui_util.hunk_rows = Some 3
         && second.Tui_util.hunk_rows = Some 1
         && first.Tui_util.hunk_header = Some "@@ -1,3 +1,2 @@"
         && contains second.Tui_util.hunk_patch "diff --git a/f b/f\n@@ -5")
  | _ -> check "hunk rows pair runs" false

(* --- mini form (util/form.ts via mini/form.shared.ts):
       formSelected finds a string answer in multiselect rows and
       sends an unmatched custom string to the custom row,
       formRows gives a number field no rows even with options,
       and the required-empty wording keys off the field type
       even for a wrongly-typed empty string --- *)

let () =
  let open Mini_service in
  let option value : form_option =
    { value; label = value; description = None }
  in
  let tags =
    form_field ~key:"tags" ~custom:true
      ~options:[ option "one"; option "two" ]
      F_multiselect
  in
  check "mini selected multiselect string"
    (form_selected (Some tags) (Some (Str "two")) = 1
     && form_selected (Some tags) (Some (Str "custom")) = 2
     && form_selected (Some tags) (Some (Str_list [ "two" ])) = 0
     && form_selected (Some tags) None = 0);
  check "mini rows number with options none"
    (form_rows
       (Some
          (form_field ~key:"n" ~options:[ option "one" ] F_number))
     = []);
  check "mini validate required empty wording"
    (form_validate_value
       (form_field ~key:"tags" ~required:true
          ~options:[ option "one" ] F_multiselect)
       (Some (Str ""))
     = Some "Select at least one option"
     && form_validate_value
          (form_field ~key:"t" ~required:true F_string)
          (Some (Str_list []))
        = Some "Answer required"
     && form_validate_value
          (form_field ~key:"t" ~options:[] F_string)
          (Some (Str "x"))
        = Some "Select an available option"
     && form_validate_value
          (form_field ~key:"tags" ~options:[] F_multiselect)
          (Some (Str_list [ "x" ]))
        = Some "Select only available options")

(* --- session form rows memo (routes/session/form.tsx): a
       multiselect answer's unknown values grow extra rows,
       duplicates kept, configured values not repeated --- *)

let () =
  let open Form_present in
  let field =
    make_field ~key:"tags"
      ~options:[ ("a", "A", None) ]
      ~default:
        (Json.Array [ Json.String "x"; Json.String "x"; Json.String "a" ])
      "multiselect"
  in
  let view = create_view ~title:"t" ~fields:[ field ] in
  check "form rows extra duplicates kept"
    (List.map (fun (_, label, _) -> label) (rows_of view field)
     = [ "A"; "x"; "x" ])

(* --- mini mono/splash/footer.width: monoToolText keys off the head before the
       last separator, so a second separator defeats the
       completed/patch/N-questions match, entry splash stages stop at the first non-fitting
       stage without backfilling the version, path stages upgrade
       shortest-suffix first, and the statusline policy returns
       required groups alone on overflow and stops stage
       admission at the first non-fitting stage --- *)

let () =
  let sep = " \u{b7} " in
  check "mono tool text heads"
    (Mini.mono_tool_text ("3 questions" ^ sep ^ "done") true
     = "3 questions - done"
     && Mini.mono_tool_text ("patch" ^ sep ^ "a/f") true
        = "patch - a/f"
     && Mini.mono_tool_text ("bash completed" ^ sep ^ "1s") true
        = "bash completed - 1s"
     && Mini.mono_tool_text ("questions" ^ sep ^ "done") true
        = "questions" ^ sep ^ "done"
     && Mini.mono_tool_text ("patch" ^ sep ^ "a" ^ sep ^ "b") true
        = "patch" ^ sep ^ "a" ^ sep ^ "b"
     && Mini.mono_tool_text ("patch" ^ sep ^ "a/f") false
        = "patch" ^ sep ^ "a/f");
  check "entry splash no backfill"
    (Mini.entry_splash_layout ~width:16 ~version:"1"
       ~detail:"/x/longleafname" ~mono:true
     = ("[O] oc mini", ""));
  check "entry splash shortest path first"
    (Mini.entry_splash_layout ~width:16 ~version:""
       ~detail:"/aa/bb/cc" ~mono:false
     = ("\u{25aa} oc mini", " \u{b7} \u{2026}/cc"));
  let ids groups =
    List.map (fun group -> group.Mini.group_id) groups
  in
  check "statusline required overflow alone"
    (ids
       (Mini.footer_statusline_policy ~width:10 ~mono:false
          ~status:("working on it", None) ~model:("model", None) ())
     = [ Mini.Group_status ]);
  check "statusline stage stop no backfill"
    (ids
       (Mini.footer_statusline_policy ~width:30 ~mono:false
          ~model:("m", None)
          ~agent:"a-very-long-agent-name-that-overflows"
          ~context:("ctx", "ctx full") ())
     = [ Mini.Group_model ])
