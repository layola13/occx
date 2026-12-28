(* par243 diff/file_changes/review TUI parity vs original v2.6.6:
   - util/diff.ts splitPatchHunks was missing; splitAddedPatch
     accepted a header without the closing @@ and count 0.
   - patch-diff gutter width comes from hunk header ends; a
     "+++ " added content line inside a hunk is not a header.
   - diff-viewer patchFileIndexes ignores tree collapse (files
     vanished from the patch list when a directory folded);
     reviewed files collapse to their header card; image files
     read "Image" with committed/patch-less fallback lines;
     toggle_file_tree gates on !compact (88), toggle_view on the
     patch pane >= 100; single-patch exhausted last file does
     not reopen on a second mark_reviewed; reopening resets
     reviewed.
   - parse_patch keeps binary/mode-only files (name-status list
     in the original) and counts +++ / --- content lines. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par243: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let diff_file file patch additions deletions status : Tui_feature.diff_file =
  { file; patch; additions; deletions; status }

let make_state ?(width = 120) ?(height = 30) files =
  let session = Session.create_new ~title:"t" () in
  Session.add_user session "hi";
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width ~height tui in
  Tui_app.set_screens state
    {
      Tui_screens.default_data with
      diff_files = files;
      diff_source = "working";
      diff_source_detail = Some "vs HEAD";
    }

let lines_text state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let key c = `Key (`ASCII c, [])
let step state event = fst (Tui_app.step_term_event state event)
let open_diff state = fst (Tui_app.dispatch_command state "diff.open")

let () =
  (* --- util/diff.ts splitPatchHunks --- *)
  let patch =
    "diff --git a/f b/f\n--- a/f\n+++ b/f\n@@ -1,3 +1,3 @@\n ctx\n-old\n\
     +new\n@@ -10,2 +10,4 @@ tail\n-a\n+b\n+c\n+d\n"
  in
  (match Tui_util.split_patch_hunks patch with
   | [ first; second ] ->
       check "hunk1 header" (first.hunk_header = Some "@@ -1,3 +1,3 @@");
       (* ctx row + max(1 del, 1 add) *)
       check "hunk1 rows" (first.hunk_rows = Some 2);
       check "hunk2 header" (second.hunk_header = Some "@@ -10,2 +10,4 @@ tail");
       (* max(1, 3) *)
       check "hunk2 rows" (second.hunk_rows = Some 3);
       check "prefix kept"
         (contains second.hunk_patch "diff --git a/f b/f"
         && contains second.hunk_patch "@@ -10,2 +10,4 @@ tail")
   | _ -> check "two hunks" false);
  (match Tui_util.split_patch_hunks "@@ -1 +1 @@\n-a\n+b\n" with
   | [ only ] ->
       check "single hunk no header" (only.hunk_header = None);
       check "single hunk no rows" (only.hunk_rows = None)
   | _ -> check "single hunk" false);
  check "no hunk"
    (match Tui_util.split_patch_hunks "plain" with
     | [ only ] -> only.hunk_patch = "plain"
     | _ -> false);
  (* splitRows: blank context counts, \ No newline does not *)
  check "split rows blank/backslash"
    (Tui_util.split_hunk_rows "@@ -1,2 +1,2 @@\n\n-a\n+b\n\\ No newline at end of file"
     = 2);
  (* header parsing strictness *)
  check "header ok"
    (Tui_util.parse_hunk_header "@@ -1,3 +10 @@ fn" = Some (1, 3, 10, 1));
  check "header rejects junk" (Tui_util.parse_hunk_header "@@ foo" = None);
  check "header rejects content" (Tui_util.parse_hunk_header "+@@ -1 +1 @@" = None);

  (* --- splitAddedPatch header strictness --- *)
  check "added no closing @@"
    (Tui_util.split_added_patch "@@ -0,0 +1,2\n+one\n+two" 2 = None);
  check "added count 0"
    (Tui_util.split_added_patch "@@ -0,0 +1,0 @@\n" 2 = None);
  check "added ok"
    (Tui_util.split_added_patch "@@ -0,0 +1,2 @@\n+one\n+two" 2 <> None);

  (* --- parse_diff: +++ / --- content lines inside a hunk --- *)
  let rows =
    Tui_message.parse_diff
      "--- a/f\n+++ b/f\n@@ -1 +1 @@\n--- removed header-like\n\
       +++ added header-like\n"
  in
  check "content rows kept"
    (rows
     = [
         Tui_message.Hunk "@@ -1 +1 @@";
         Tui_message.Removed (1, "-- removed header-like");
         Tui_message.Added (1, "++ added header-like");
       ]);
  (* gutter digits from header ends: hunk reaching line 1000 pads
     even the first rows to 4 digits *)
  let rendered =
    Tui_message.diff_lines ~color:false ~view:Tui_message.Unified ~width:40
      "@@ -999,2 +999,2 @@\n ctx\n-old\n+new\n"
  in
  check "gutter width" (contains (List.hd rendered) "  999 ");

  (* --- parse_patch: binary / mode-only / counts --- *)
  let files =
    Tui_feature.parse_patch
      "diff --git a/img.png b/img.png\nindex 111..222 100644\n\
       Binary files a/img.png and b/img.png differ\n\
       diff --git a/run.sh b/run.sh\nold mode 100644\nnew mode 100755\n\
       diff --git a/f.txt b/f.txt\n--- a/f.txt\n+++ b/f.txt\n\
       @@ -1 +1 @@\n--- old\n+++ new\n"
  in
  check "binary+mode kept" (List.length files = 3);
  check "binary file" ((List.nth files 0).file = "img.png");
  check "mode file" ((List.nth files 1).file = "run.sh");
  let f = List.nth files 2 in
  check "content counts" (f.additions = 1 && f.deletions = 1);
  (* deleted file named from --- side *)
  let files =
    Tui_feature.parse_patch
      "diff --git a/gone.txt b/gone.txt\ndeleted file mode 100644\n\
       --- a/gone.txt\n+++ /dev/null\n@@ -1 +0,0 @@\n-bye\n"
  in
  check "deleted"
    (match files with
     | [ f ] -> f.file = "gone.txt" && f.status = "deleted" && f.deletions = 1
     | _ -> false);

  (* --- image / fallback --- *)
  check "image ext" (Tui_feature.is_diff_image_file "a/b.PNG");
  check "image jpeg" (Tui_feature.is_diff_image_file "x.jpeg");
  check "not image" (not (Tui_feature.is_diff_image_file "x.png.txt"));
  let img = diff_file "img.png" "" 0 0 "modified" in
  check "committed image fallback"
    (Tui_feature.diff_file_fallback ~mode:"committed" img
     = Some
         "Committed image preview unavailable. The working-tree image \
          is not shown.");
  check "no patch fallback"
    (Tui_feature.diff_file_fallback ~mode:"working"
       (diff_file "a.ml" "" 0 0 "modified")
     = Some "No patch available for this file.");
  check "deleted image fallback"
    (Tui_feature.diff_file_fallback ~mode:"working"
       (diff_file "img.png" "" 0 0 "deleted")
     = Some
         "Deleted image. The previous revision is not available for \
          preview.");
  check "patch no fallback"
    (Tui_feature.diff_file_fallback ~mode:"working"
       (diff_file "a.ml" "@@ -1 +1 @@\n-a\n+b\n" 1 1 "modified")
     = None);

  (* --- layout thresholds --- *)
  check "tree width" (Tui_feature.diff_file_tree_width 200 = 40);
  check "tree width min" (Tui_feature.diff_file_tree_width 88 = 30);
  (* width 120, tree 30, inset 4 -> pane 86 < 100: no split *)
  check "split pane" (not (Tui_feature.diff_split_available ~width:120 ~tree:true));
  check "split no tree" (Tui_feature.diff_split_available ~width:120 ~tree:false);
  check "pane width" (Tui_feature.diff_patch_pane_width ~width:120 ~tree:true = 86);

  (* --- patch_file_indexes ignores collapse; reviewed collapse --- *)
  let files =
    [
      diff_file "src/a.ml" "@@ -1 +1 @@\n-old a\n+new a\n" 1 1 "modified";
      diff_file "src/b.ml" "@@ -1 +1 @@\n-old b\n+new b\n" 1 1 "modified";
      diff_file "top.ml" "@@ -1 +1 @@\n-old t\n+new t\n" 1 1 "modified";
    ]
  in
  check "ordered indexes" (Tui_feature.patch_file_indexes files = [ 0; 1; 2 ]);
  let lines, _, anchors =
    Tui_feature.diff_body_lines ~files ~visible:[ 0; 1 ] ~reviewed:[ "src/a.ml" ]
  in
  let text = String.concat "\n" lines in
  check "reviewed collapsed" (not (contains text "new a"));
  check "unreviewed shown" (contains text "new b");
  check "reviewed no hunk anchor"
    (List.for_all (fun (file_index, _, _) -> file_index <> 0) anchors);
  (* jump_hunk past the selected end is a no-op *)
  check "jump past end"
    (Tui_feature.jump_hunk ~anchors:[ (0, 0, 10) ] ~selected:(Some (0, 0, 8))
       ~scroll_top:8 1
     = None);
  check "jump before start"
    (Tui_feature.jump_hunk ~anchors:[ (0, 0, 10); (0, 1, 20) ]
       ~selected:(Some (0, 0, 8)) ~scroll_top:8 (-1)
     = None);

  (* --- TUI: collapse keeps files, reviewed collapses, reopen resets --- *)
  let state = open_diff (make_state files) in
  check "diff open" (contains (lines_text state) "new a");
  (* fold src/ via Left on current file: patch list must keep a/b *)
  let state = step state (`Key (`Arrow `Left, [])) in
  let text = lines_text state in
  check "fold keeps patch a" (contains text "new a");
  check "fold keeps patch b" (contains text "src/b.ml");
  (* mark first file reviewed: body collapses *)
  let state = open_diff (make_state files) in
  let state = step state (key 'm') in
  check "reviewed set" (state.Tui_app.diff_reviewed = [ "src/a.ml" ]);
  check "reviewed body gone" (not (contains (lines_text state) "new a"));
  check "other body stays" (contains (lines_text state) "new b");
  (* close + reopen resets reviewed *)
  let state = step state (`Key (`Escape, [])) in
  let state = open_diff state in
  check "reopen resets reviewed" (state.Tui_app.diff_reviewed = []);

  (* --- TUI: single-patch exhausted --- *)
  let state = open_diff (make_state files) in
  let state = step state (key 's') in
  check "single on" state.Tui_app.diff_single;
  let state = step state (key 'm') in
  check "advance to b" (state.Tui_app.diff_selected = Some 1);
  let state = step state (key 'm') in
  check "advance to top" (state.Tui_app.diff_selected = Some 2);
  let state = step state (key 'm') in
  check "exhausted set" (state.Tui_app.diff_exhausted = Some 2);
  let state = step state (key 'm') in
  check "exhausted no reopen"
    (List.mem "top.ml" state.Tui_app.diff_reviewed
    && state.Tui_app.diff_exhausted = Some 2);

  (* --- TUI: toggle thresholds --- *)
  (* width 100: not compact (88), tree toggle works (was <110) *)
  let state = open_diff (make_state ~width:100 files) in
  let state = step state (key 'b') in
  check "tree toggle at 100" (not state.Tui_app.diff_tree);
  (* width 120 docked is compact; f to fullscreen, then with
     tree: pane 86, view toggle is a no-op (par265 docked) *)
  let state = open_diff (make_state ~width:120 files) in
  let state = step state (key 'f') in
  let before = state.Tui_app.diff_view in
  let state = step state (key 'v') in
  check "view toggle gated by pane" (state.Tui_app.diff_view = before);
  (* hide tree first: pane 116, toggle works *)
  let state = step state (key 'b') in
  let state = step state (key 'v') in
  check "view toggle without tree" (state.Tui_app.diff_view <> before);

  (* --- TUI: image header + fallback line --- *)
  let files =
    [
      diff_file "img.png" "" 0 0 "modified";
      diff_file "a.ml" "" 0 0 "modified";
    ]
  in
  let state = open_diff (make_state files) in
  let text = lines_text state in
  check "image header" (contains text "img.png" && contains text "Image");
  check "no patch line" (contains text "No patch available for this file.");

  print_endline "par243 ok"
