(* par565: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   routes/session/{sidebar,form}.tsx,
   feature-plugins/system/diff-viewer{,-file-tree,-file-menu,
   -image}.tsx + diff-viewer-file-tree-utils.ts,
   component/patch-diff.tsx, util/{diff,form,usage-limits}.ts,
   mini/{form,session,variant,catalog,scrollback}.shared.ts,
   mini/{footer.form,mono,splash,verbosity,turn-summary}.ts(x)).

   No provable 1:1 gap found in this lane: the areas above were
   rechecked item by item and matched (TS/cli-rs divergences
   settled by earlier lanes -- mini formUnsupported check order,
   session-form empty-multiselect twin rule, splash title
   whitespace/truncate counting, formatDollars half-even --
   left as they stand).  This test pins edge semantics probed
   in this lane that earlier lines did not pin; zero library
   change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par565: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line needle lines = List.exists (fun line -> contains line needle) lines

(* --- sidebar limit/footer (limit.tsx, footer.tsx,
       util/usage-limits.ts formatDollars): grouping, a negative
       sub-cent amount keeps its sign ("-$0.00", the < $0.01
       sliver rule is positive-only), an unknown MCP status
       labels by its raw status string (Switch fallback), and
       the footer directory row costs its row plus the gap-1
       between it and the onboarding card --- *)

let () =
  check "format dollars grouping"
    (Tui_util.format_dollars 1234567.891 = "$1,234,567.89"
     && Tui_util.format_dollars 1000. = "$1,000");
  check "format dollars negative sub-cent"
    (Tui_util.format_dollars (-0.001) = "-$0.00"
     && Tui_util.format_dollars (-5.) = "-$5");
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~mcp:[ { Tui_sidebar.name = "odd"; status = Tui_sidebar.Other_mcp "weird" } ]
      ()
  in
  check "mcp unknown status raw label"
    (any_line "weird" (Tui_sidebar.mcp_section ~width:42 sidebar));
  let body directory =
    snd
      (Tui_sidebar.sidebar_scroll_area ~terminal_height:30 ~width:42
         ~height:30
         (Tui_sidebar.create_sidebar ~color_enabled:false ~onboarding:true
            ?directory ()))
  in
  check "footer directory costs row plus gap"
    (body None - body (Some "~/proj") = 2)

(* --- diff file tree (diff-viewer-file-tree-utils.ts):
       duplicate paths keep both file rows in id order, a
       directory sorts before a same-named file, a collapsed
       chain expands on its head id only (an intermediate id in
       the set does not open it, the head alone does), toggle
       ignores file/out-of-range ids, movePatchFileIndex sends
       an unknown current to the first index even backwards and
       clamps at both ends, singlePatchFileIndex keeps a
       selected 0 --- *)

let diff_file file : Tui_feature.diff_file =
  { file; patch = ""; additions = 1; deletions = 0; status = "modified" }

let () =
  let open Tui_feature in
  let tree =
    build_file_tree [ diff_file "a/x.txt"; diff_file "a/x.txt"; diff_file "a" ]
  in
  let rows = flatten_file_tree tree in
  check "tree duplicates kept, directory first"
    (List.map (fun row -> row.row_name) rows = [ "a"; "x.txt"; "x.txt"; "a" ]
     && ordered_patch_file_indexes rows = [ 0; 1; 2 ]);
  let chain =
    build_file_tree [ diff_file "a/b/c/f.txt"; diff_file "a/b/c/g.txt" ]
  in
  let head = (List.hd (flatten_file_tree chain)).row_id in
  let intermediate =
    List.filter (fun id -> id <> head) (all_expanded_directories chain)
  in
  check "tree chain expands on head only"
    (List.length (flatten_file_tree ~expanded:intermediate chain) = 1
     && List.length (flatten_file_tree ~expanded:[ head ] chain) = 3);
  check "tree toggle ignores file and range"
    (toggle_directory chain [ head ] (Some 999) = [ head ]
     && toggle_directory chain [] (Some 4) = []);
  check "tree parents are the ancestor directories"
    (List.sort compare (file_parent_directories chain 0)
     = List.sort compare (head :: intermediate)
     && file_parent_directories chain 99 = []);
  check "move patch index unknown current goes first"
    (move_patch_file_index [ 3; 5; 7 ] (Some 4) (-1) = Some 3
     && move_patch_file_index [ 3; 5; 7 ] None 1 = Some 3
     && move_patch_file_index [] (Some 3) 1 = None);
  check "move patch index clamps"
    (move_patch_file_index [ 3; 5; 7 ] (Some 7) 5 = Some 7
     && move_patch_file_index [ 3; 5; 7 ] (Some 3) (-5) = Some 3);
  check "single patch index keeps selected zero"
    (single_patch_file_index (Some 0) (Some 2) (Some 3) = Some 0
     && single_patch_file_index None None (Some 3) = Some 3
     && single_patch_file_index None None None = None)

(* --- util/diff.ts: a +1,0 header has no added body to split
       (the empty slice is one empty line, never count 0), a
       size past the count yields one chunk, header trailing
       text and the file prefix survive, and a lone hunk (or no
       hunk) comes back whole with no header/rows --- *)

let () =
  check "added patch zero count unsplittable"
    (Tui_util.split_added_patch "@@ -0,0 +1,0 @@\n" 10 = None);
  (match
     Tui_util.split_added_patch
       "diff --git a/f b/f\n@@ -0,0 +1,2 @@ func\n+one\n+two\n" 10
   with
   | Some [ chunk ] ->
       check "added patch one chunk keeps prefix"
         (chunk.Tui_util.patch
          = "diff --git a/f b/f\n@@ -0,0 +1,2 @@\n+one\n+two"
          && chunk.Tui_util.rows = 2
          && chunk.Tui_util.lines = [ "+one"; "+two" ])
   | _ -> check "added patch one chunk keeps prefix" false);
  (match Tui_util.split_patch_hunks "@@ -1 +1 @@\n-a\n+b\n" with
   | [ hunk ] ->
       check "single hunk whole"
         (hunk.Tui_util.hunk_header = None
          && hunk.Tui_util.hunk_rows = None
          && hunk.Tui_util.hunk_patch = "@@ -1 +1 @@\n-a\n+b\n")
   | _ -> check "single hunk whole" false);
  (match Tui_util.split_patch_hunks "no hunks here" with
   | [ hunk ] ->
       check "no hunk whole" (hunk.Tui_util.hunk_patch = "no hunks here")
   | _ -> check "no hunk whole" false)

(* --- mini form (mini/form.shared.ts): a number commit keeps
       the typed text in custom ("1.50") while the answer is
       the number, an empty optional commit clears answer and
       custom, formPlaceholder keeps an empty placeholder and
       ignores number bounds (unlike the session form), mini
       formSingle covers external/textual but not multiselect
       (the session form's single is the opposite corner), a
       move with no rows keeps the error, and an unacknowledged
       external field blocks the answer --- *)

let () =
  let open Mini_service in
  let number_form =
    { id = "f"; session_id = "s"; fields = [ form_field ~key:"n" F_number ] }
  in
  let state = form_commit_input (form_create number_form) number_form " 1.50 " in
  check "mini number commit keeps typed custom"
    (List.assoc_opt "n" state.answers = Some (Num 1.5)
     && List.assoc_opt "n" state.custom_text = Some "1.50"
     && not state.editing);
  let state = form_commit_input state number_form "  " in
  check "mini empty commit clears answer"
    (List.assoc_opt "n" state.answers = None
     && List.assoc_opt "n" state.custom_text = Some "");
  check "mini placeholder corners"
    (form_placeholder
       (Some (form_field ~key:"t" ~placeholder:"" F_string))
     = ""
     && form_placeholder
          (Some (form_field ~key:"n" ~minimum:2. ~maximum:9. F_number))
        = "Enter a number"
     && form_placeholder None = "Enter a number");
  let single_of field =
    form_single { id = "f"; session_id = "s"; fields = [ field ] }
  in
  check "mini single corners"
    (single_of (form_field ~key:"e" ~url:"https://127.0.0.1" F_external)
     && single_of (form_field ~key:"t" F_string)
     && not
          (single_of
             (form_field ~key:"m"
                ~options:[ { value = "a"; label = "A"; description = None } ]
                F_multiselect)));
  let stuck =
    { (form_create number_form) with error = "boom"; selected = 3 }
  in
  check "mini move no rows keeps error"
    ((form_move stuck number_form 1).error = "boom");
  let external_form =
    {
      id = "f";
      session_id = "s";
      fields =
        [ form_field ~key:"e" ~url:"https://127.0.0.1" F_external ];
    }
  in
  let state = form_create external_form in
  check "mini external blocks answer"
    (form_answer external_form state = None
     && form_validate external_form state
        = Some "Acknowledge https://127.0.0.1");
  let state =
    form_acknowledge
      { state with external_ready = [ "e" ] }
      external_form
  in
  check "mini external acknowledged answers"
    (form_answer external_form state = Some [ ("e", Bool true) ])

(* --- session form (routes/session/form.tsx): a when condition
       on an unanswered, external, or later field hides the
       field for both ops (external answers never enter the
       accumulator), an answered optional empty string counts
       completed, inactive answers never reach the reply, a
       committed configured option clears the custom text, and
       a failed commit blocks forward motion only --- *)

let () =
  let open Form_present in
  let when_field key op value =
    make_field ~key
      ~when_:[ { when_key = "gate"; when_op = op; when_value = value } ]
      "string"
  in
  let view =
    create_view ~title:"t"
      ~fields:
        [
          make_field ~key:"gate" "string";
          when_field "neq" "neq" (Json.String "x");
          when_field "eq" "eq" (Json.String "x");
        ]
  in
  check "form when unanswered hides both ops"
    (List.map (fun field -> field.key) (active_fields view) = [ "gate" ]);
  let view =
    {
      view with
      answers = [ ("gate", Json.String "y") ];
    }
  in
  check "form when neq shows, eq hides"
    (List.map (fun field -> field.key) (active_fields view)
     = [ "gate"; "neq" ]);
  let external_gate =
    create_view ~title:"t"
      ~fields:
        [
          make_field ~key:"gate" ~url:"https://127.0.0.1" "external";
          when_field "eq" "eq" (Json.Bool true);
        ]
  in
  let external_gate =
    { external_gate with answers = [ ("gate", Json.Bool true) ] }
  in
  check "form when external reference hides"
    (List.map (fun field -> field.key) (active_fields external_gate)
     = [ "gate" ]);
  let optional =
    create_view ~title:"t" ~fields:[ make_field ~key:"t" "string" ]
  in
  let optional = { optional with answers = [ ("t", Json.String "") ] } in
  check "form optional empty completed"
    (answered_count optional = 1
     && reply_answers optional = [ ("t", Json.String "") ]);
  let choice =
    create_view ~title:"t"
      ~fields:
        [
          make_field ~key:"c" ~custom:true
            ~options:[ ("a", "A", None); ("b", "B", None) ]
            "string";
          make_field ~key:"other" "string";
        ]
  in
  let choice = { choice with text = "a"; editing = true } in
  let committed, ok = commit_input choice in
  check "form configured commit clears custom"
    (ok
     && List.assoc_opt "c" committed.answers = Some (Json.String "a")
     && List.assoc_opt "c" committed.custom = Some "");
  let required =
    create_view ~title:"t"
      ~fields:
        [
          make_field ~key:"a" ~required:true "string";
          make_field ~key:"b" ~required:true "string";
        ]
  in
  let required = { required with tab = 1; text = "" } in
  check "form failed commit forward stays, backward leaves"
    ((submit_input required 1).tab = 1
     && (submit_input required (-1)).tab = 0)

(* --- mini verbosity (mini/verbosity.ts): a custom knob set
       equidistant from two presets cycles from the earlier
       one, and cycling a custom set at the nearest end still
       emits a change (only an exact preset at its end is a
       no-op) --- *)

let () =
  let open Mini_service in
  let options knobs =
    match knobs with
    | [ thinking; tools; shell; summary; footer ] ->
        {
          Mini.default_options with
          Mini.thinking_show = thinking;
          tools_show = tools;
          shell_output_show = shell;
          turn_summary_show = summary;
          footer_show = footer;
        }
    | _ -> assert false
  in
  (* distance 1 from both default and everything *)
  let tied = options [ true; true; false; true; true ] in
  check "verbosity custom tie cycles from earlier"
    (match_verbosity tied = Custom_verbosity
     && cycle_verbosity tied 1 = Everything
     && cycle_verbosity tied (-1) = Quiet);
  (* distance 1 from quiet only *)
  let near_quiet = options [ true; false; false; false; false ] in
  check "verbosity custom at end still changes"
    (verbosity_change near_quiet (-1) = Some Quiet
     && verbosity_change (options [ false; false; false; false; false ]) (-1)
        = None)
