(* par485: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (tag bd15a6c2, read as text only: cli-rs tui plugins
   sidebar_{context,limit,mcp,todo,footer}.rs, routes/session/
   {sidebar,form}.rs, plugins/diffs/{tree,view,viewer,load,
   sources,base_branch,file_menu,help,keys}.rs, ui/{form,diff}.rs,
   store/forms.rs, mini/{subagents,settings,variants,splash}.rs,
   mini/footers/{menu,panel,form}.rs, mini/prompt/{complete,
   history,images,menu,parts,queue,status}.rs, and the TS twins
   feature-plugins/sidebar/{todo,mcp}.tsx, util/{todo,form,
   locale}.ts, mini/footer.prompt.tsx).

   No provable divergence found this round: the candidate
   edges below all match the original, so they are pinned
   here with zero library change. Two apparent divergences
   were TS-vs-Rust surface splits where ococ already follows
   the shipped TS surface and must not move: mention fuzzy
   keys are the raw value (footer.prompt.tsx mention branch
   keys ["value",...]; only the slash branch trimEnds, and
   complete.rs unifies both under Rust trim_end), and the
   single-patch toggle prefers the selected file over the
   scroll anchor (diff-viewer.tsx singlePatchFileIndex
   (selected, current, first); viewer.rs toggle_single reads
   current first). Recorded gaps, not half-done: mini has no
   subagents panel/inspector (footers/mod.rs Route::Subagents
   spec, close_on_first_up) and the known editor-context /
   ses_ mention / mini submitting gaps. *)

open Ocaml_opencode_lib
module S = Mini_service
module F = Tui_feature

let check name cond = if not cond then failwith ("par485: " ^ name)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

(* --- diff tree: a collapsed chain expands by its head id only
   (diffs/tree.rs flatten: expanded.contains(&id) on the chain
   head; the middle links never gate the children) --- *)

let diff_file file =
  { F.file; patch = ""; additions = 0; deletions = 0; status = "modified" }

let () =
  let files =
    List.map diff_file [ "a/b/c/one.txt"; "a/b/c/two.txt"; "top.txt" ]
  in
  let tree = F.build_file_tree files in
  let names rows = List.map (fun (r : F.tree_row) -> r.row_name) rows in
  let head =
    Array.to_list tree.nodes
    |> List.find (fun (n : F.tree_node) -> n.name = "a")
  in
  let middle =
    Array.to_list tree.nodes
    |> List.find (fun (n : F.tree_node) -> n.name = "b")
  in
  check "chain collapsed"
    (names (F.flatten_file_tree ~expanded:[] tree) = [ "a/b/c"; "top.txt" ]);
  check "chain middle expanded still collapsed"
    (names (F.flatten_file_tree ~expanded:[ middle.id ] tree)
    = [ "a/b/c"; "top.txt" ]);
  check "chain head expanded shows children"
    (names (F.flatten_file_tree ~expanded:[ head.id ] tree)
    = [ "a/b/c"; "one.txt"; "two.txt"; "top.txt" ]);
  check "no expanded set shows everything"
    (names (F.flatten_file_tree tree)
    = [ "a/b/c"; "one.txt"; "two.txt"; "top.txt" ]);
  check "patch indexes ignore collapse"
    (F.patch_file_indexes files = [ 0; 1; 2 ]);
  (* parents_of: every ancestor directory of the file node *)
  let parents = F.file_parent_directories tree 0 in
  check "file parents are the chain"
    (List.map (fun id -> tree.nodes.(id).name) parents = [ "a"; "b"; "c" ]);
  check "root file has no parents" (F.file_parent_directories tree 2 = []);
  check "unknown file has no parents"
    (F.file_parent_directories tree 99 = [])

(* --- diff tree chain truncation boundaries
   (diffs/tree.rs truncate_directory_chain + its unit test) --- *)

let () =
  check "chain exact fit kept"
    (F.truncate_directory_chain "a/b/c/d" 7 = "a/b/c/d");
  check "chain drops whole segments"
    (F.truncate_directory_chain "alpha/beta/gamma/delta" 14
    = "\u{2026}/gamma/delta");
  check "chain segment over budget dropped"
    (F.truncate_directory_chain "alpha/beta/gamma/delta" 12
    = "\u{2026}/delta");
  check "chain last segment exact"
    (F.truncate_directory_chain "longname/x" 3 = "\u{2026}/x");
  check "chain wide kept" (F.truncate_directory_chain "a/b/c/d" 20 = "a/b/c/d")

(* --- diff heading: negative counts keep their sign in the
   counts width (diffs/view.rs heading: additions.to_string()
   length includes the minus) --- *)

let () =
  let file =
    {
      F.file = "a.txt";
      patch = "";
      additions = -5;
      deletions = 3;
      status = "modified";
    }
  in
  let line =
    F.diff_heading_line ~width:40 ~compact:false ~reviewed:false file
  in
  check "heading negative counts" (contains line "+-5 -3");
  check "heading fills width" (Tui.text_width line = 40)

(* --- mini grouped menu rows: an empty category never starts
   or resets a group; a returning category re-headers with a
   spacer; compact suppresses both (footers/menu.rs
   grouped_rows) --- *)

let () =
  let item display category =
    S.menu_item ~display ~value:display ~category ()
  in
  let shape rows =
    List.map
      (function
        | `Spacer -> "spacer"
        | `Header label -> "header:" ^ label
        | `Item (index, _) -> "item:" ^ string_of_int index)
      rows
  in
  check "grouped empty category keeps group"
    (shape
       (S.menu_grouped_rows
          [ item "a" "One"; item "b" ""; item "c" "One" ])
    = [ "header:One"; "item:0"; "item:1"; "item:2" ]);
  check "grouped returning category re-headers"
    (shape
       (S.menu_grouped_rows
          [ item "a" "One"; item "b" "Two"; item "c" "One" ])
    = [
        "header:One";
        "item:0";
        "spacer";
        "header:Two";
        "item:1";
        "spacer";
        "header:One";
        "item:2";
      ]);
  check "grouped compact suppresses headers"
    (shape
       (S.menu_grouped_rows ~compact:true
          [ item "a" "One"; item "b" "Two" ])
    = [ "item:0"; "item:1" ]);
  check "grouped first row no spacer"
    (shape (S.menu_grouped_rows [ item "a" ""; item "b" "One" ])
    = [ "item:0"; "spacer"; "header:One"; "item:1" ])

(* --- mini panel layout boundaries (footers/panel.rs layout
   + its unit test: available = max(3, height-1), compact
   below limit+6) --- *)

let () =
  check "panel layout roomy" (S.panel_layout ~height:30 () = (false, 6, 10));
  check "panel layout exact fit not compact"
    (S.panel_layout ~height:17 () = (false, 6, 10));
  check "panel layout one short compact"
    (S.panel_layout ~height:16 () = (true, 2, 10));
  check "panel layout short" (S.panel_layout ~height:8 () = (true, 2, 5));
  check "panel layout floor" (S.panel_layout ~height:2 () = (true, 2, 1));
  check "panel layout subagent rows"
    (S.panel_layout ~height:30 ~limit:S.subagent_list_rows ()
    = (false, 6, 12))

(* --- mini menu selection margin walk (prompt/menu.rs
   Selection::step/reconcile/rows + its unit test) --- *)

let () =
  let step state dir = S.menu_move state 10 dir in
  let rec steps state dir n =
    if n = 0 then state else steps (step state dir) dir (n - 1)
  in
  let sel state = (state.S.selected, state.S.offset) in
  let state = S.menu_create ~limit:8 () in
  let state = steps state 1 5 in
  check "menu margin holds offset" (sel state = (5, 0));
  let state = step state 1 in
  check "menu margin steps offset" (sel state = (6, 1));
  let state = steps state 1 10 in
  check "menu clamps at end" (sel state = (9, 2));
  let state = steps state (-1) 5 in
  check "menu up margin holds" (sel state = (4, 2));
  let state = step state (-1) in
  check "menu up margin steps" (sel state = (3, 1));
  check "menu reconcile shrinks"
    (sel
       (S.menu_reconcile
          { S.selected = 9; offset = 2; limit = 8 }
          3)
    = (2, 0));
  check "menu rows floor" (S.menu_rows (S.menu_create ~limit:8 ()) 0 = 1);
  check "menu rows cap" (S.menu_rows (S.menu_create ~limit:8 ()) 20 = 8)

(* --- mini menu text fit at narrow widths (prompt/menu.rs
   fit: mono suffix is min(width,3) dots, else one ellipsis;
   exact fit is untouched) --- *)

let () =
  check "fit exact" (S.footer_menu_text ~mono:false "short" 5 = "short");
  check "fit ellipsis" (S.footer_menu_text ~mono:false "compose in your editor" 10 = "compose i\u{2026}");
  check "fit mono dots" (S.footer_menu_text ~mono:true "compose in your editor" 10 = "compose...");
  check "fit mono width 2" (S.footer_menu_text ~mono:true "compose" 2 = "..");
  check "fit mono width 1" (S.footer_menu_text ~mono:true "compose" 1 = ".");
  check "fit mono width 0" (S.footer_menu_text ~mono:true "compose" 0 = "");
  check "fit width 1" (S.footer_menu_text ~mono:false "compose" 1 = "\u{2026}");
  check "fit width 0" (S.footer_menu_text ~mono:false "compose" 0 = "")

(* --- form tab label truncation edges (routes/session/form.rs
   truncate: chars, max-1 head, Rust trim_end, ellipsis) --- *)

let () =
  check "label exact kept" (Form_present.truncate_label 4 "abcd" = "abcd");
  check "label empty kept" (Form_present.truncate_label 4 "" = "");
  check "label max 1" (Form_present.truncate_label 1 "abc" = "\u{2026}");
  check "label one over" (Form_present.truncate_label 4 "abcde" = "abc\u{2026}")

(* --- sidebar todo fold gate: at most 2 todos never fold and
   never carry the remaining suffix, even with a persisted
   closed view; cancelled/completed do not count as remaining
   (sidebar/todo.tsx + sidebar_todo.rs view) --- *)

let () =
  let todo content status = { Tui_sidebar.content; status } in
  let render todos =
    Tui_sidebar.create_sidebar ~todo_open:false ~todos
      ~color_enabled:false ()
    |> Tui_sidebar.render_sidebar ~height:20
    |> String.concat "\n"
  in
  let two =
    render
      [
        todo "first" Tui_sidebar.Pending;
        todo "second" Tui_sidebar.In_progress;
      ]
  in
  check "todo two closed shows rows"
    (contains two "first" && contains two "second");
  check "todo two closed no suffix" (not (contains two "remaining"));
  check "todo two closed no arrow" (not (contains two "\u{25b6} Todo"));
  let four =
    render
      [
        todo "a" Tui_sidebar.Pending;
        todo "b" Tui_sidebar.In_progress;
        todo "c" Tui_sidebar.Completed;
        todo "d" Tui_sidebar.Cancelled;
      ]
  in
  check "todo remaining counts open only"
    (contains four "\u{25b6} Todo (2 remaining)")

(* --- sidebar context percent saturation (sidebar_context.rs
   usage: finite ratio past the int range saturates like the
   Rust as-cast; an overflowing ratio is no percent) --- *)

let () =
  check "percent plain"
    (Context_usage.percent_of ~raw_tokens:500. ~limit:200 = Some 250);
  check "percent no limit"
    (Context_usage.percent_of ~raw_tokens:500. ~limit:0 = None);
  check "percent overflow none"
    (Context_usage.percent_of ~raw_tokens:1e308 ~limit:1 = None);
  check "percent saturates"
    (Context_usage.percent_of ~raw_tokens:9e18 ~limit:1 = Some max_int)

let () = print_endline "test_par485 ok"
