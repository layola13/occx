(* par345: sidebar/tabs/diff/mini-form rescan vs opencode
   v2.6.6 (feature-plugins/system/diff-viewer-file-tree.tsx +
   diff-viewer.tsx, cli-rs plugins/diffs/tree.rs pane();
   sidebar/tabs/mini-form rescanned against par329/par337/
   par341, no further gap found there).

   Gap fixed: the diff file-tree pane's vertical geometry. The
   original pane keeps a top-edge row, the source header one
   row down ("full top padding keeps the heading one row
   down"), a blank margin row under the header, then the
   scroll rows, and the help footer as blank / "? help" /
   blank above the pane's bottom padding row. The port put
   the header on row 0, rows directly under it and help on
   the last row, showing five rows too many; render, mouse
   hit-testing, wheel routing, reveal and the wheel clamp now
   share the original geometry. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par345: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let make_state ?(width = 160) ?(height = 20) () =
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let diff_file ?(status = "modified") file : Tui_feature.diff_file =
  {
    file;
    patch = "@@ -1 +1 @@\n-old\n+new\n";
    additions = 1;
    deletions = 1;
    status;
  }

let files =
  [
    diff_file "src/a.ml";
    diff_file ~status:"added" "src/b.ml";
    diff_file ~status:"deleted" "lib/c.ml";
  ]

let with_diff ?width ?height ?(diff_files = files) () =
  let state = make_state ?width ?height () in
  let state =
    Tui_app.set_screens state
      {
        Tui_screens.default_data with
        diff_files;
        diff_source = "working";
      }
  in
  fst (Tui_app.dispatch_command state "diff.open")

let lines state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state

let tree_part line =
  (* tree column is diff_file_tree_width 160 = 40 cells *)
  String.sub line 0 (min 40 (String.length line))

let step state event = Tui_app.step_term_event state event

let click x y state =
  let state, _ = step state (`Mouse (`Press `Left, (x, y), [])) in
  fst (step state (`Mouse (`Release, (x, y), [])))

let () =
  (* --- visible-row helper --- *)
  check "visible rows with help"
    (Tui_feature.diff_tree_visible_rows ~height:20 ~help:true = 13);
  check "visible rows without help"
    (Tui_feature.diff_tree_visible_rows ~height:20 ~help:false = 16);
  check "visible rows clamp at zero"
    (Tui_feature.diff_tree_visible_rows ~height:5 ~help:true = 0);

  (* --- pane geometry, height 20 --- *)
  let state = with_diff () in
  let rows = lines state in
  check "frame height" (List.length rows = 20);
  let row i = List.nth rows i in
  check "top edge row blank" (String.trim (row 0) = "");
  check "source header one row down"
    (contains (tree_part (row 1)) "Uncommitted"
    && contains (tree_part (row 1)) "0/3");
  check "margin row blank in tree column"
    (String.trim (tree_part (row 2)) = "");
  check "first tree row at row 3" (contains (tree_part (row 3)) "▾ lib");
  check "tree file row rails" (contains (tree_part (row 4)) "│ ≡ c.ml");
  check "tree rows continue" (contains (tree_part (row 5)) "▾ src");
  check "help footer three rows above bottom"
    (contains (tree_part (row 17)) "? help");
  check "blank above help" (String.trim (tree_part (row 16)) = "");
  check "blank below help" (String.trim (tree_part (row 18)) = "");
  check "bottom padding row blank" (String.trim (tree_part (row 19)) = "");

  (* --- mouse geometry --- *)
  let clicked = click 5 0 state in
  check "top edge click does nothing" (clicked.Tui_app.dialog = None);
  let clicked = click 5 1 state in
  check "header click opens source dialog"
    (match clicked.Tui_app.dialog with
     | Some (Tui_app.Diff_source, _) -> true
     | _ -> false);
  let clicked = click 5 2 state in
  check "margin click selects nothing"
    (clicked.Tui_app.diff_selected = None && clicked.Tui_app.dialog = None);
  (* rows: lib(3) c.ml(4) src(5) a.ml(6) b.ml(7) *)
  let clicked = click 5 7 state in
  check "tree file click selects" (clicked.Tui_app.diff_selected = Some 1);
  let clicked = click 5 17 state in
  check "help click opens help" clicked.Tui_app.diff_help;
  let clicked = click 5 19 state in
  check "bottom padding click does nothing"
    (not clicked.Tui_app.diff_help);
  let menued, _ = step state (`Mouse (`Press `Right, (5, 6), [])) in
  check "right-click tree file opens menu"
    (menued.Tui_app.diff_menu <> None);
  let menued, _ = step state (`Mouse (`Press `Right, (5, 2), [])) in
  check "right-click margin opens no menu"
    (menued.Tui_app.diff_menu = None);

  (* --- wheel routing + visible window --- *)
  let many =
    List.init 30 (fun i ->
        diff_file (Printf.sprintf "src/f%02d.ml" i))
  in
  let state = with_diff ~height:12 ~diff_files:many () in
  let rows = lines state in
  let tree_rows_shown =
    List.filter
      (fun line -> contains (tree_part line) "≡ f")
      rows
  in
  (* five scroll rows: the src directory plus four files *)
  check "height 12 shows five tree rows"
    (List.length tree_rows_shown = 4
    && contains (tree_part (List.nth rows 3)) "▾ src");
  let wheeled, _ =
    step state (`Mouse (`Press (`Scroll `Down), (5, 1), []))
  in
  check "wheel over tree header does not scroll tree"
    (wheeled.Tui_app.diff_tree_scroll = 0);
  let wheeled, _ =
    step state (`Mouse (`Press (`Scroll `Down), (5, 4), []))
  in
  check "wheel over tree rows scrolls tree only"
    (wheeled.Tui_app.diff_tree_scroll > 0
    && wheeled.Tui_app.diff_scroll = 0);
  (* reveal: stepping to the last file keeps it in the window *)
  let state =
    List.fold_left
      (fun state _ -> fst (step state (`Key (`ASCII 'n', []))))
      state (List.init 29 (fun i -> i))
  in
  let text = String.concat "\n" (lines state) in
  check "reveal shows selected last file" (contains text "f29.ml");
  check "reveal scrolled past first file"
    (not (contains text "≡ f00.ml"));

  (* --- no-tree compact geometry unchanged --- *)
  let state = with_diff ~width:80 () in
  let rows = lines state in
  check "compact header on row 0" (contains (List.nth rows 0) "Uncommitted");
  check "compact has no tree" (not (contains (String.concat "\n" rows) "▾"));

  print_endline "test_par345 ok"
