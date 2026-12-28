(* par445: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: tui routes/session/sidebar.tsx +
   feature-plugins/sidebar/*, util/diff.ts + cli-rs ui/diff.rs,
   mini prompt.shared/form.shared/verbosity/splash.ts,
   util/form.ts + cli-rs mini footers/form.rs).

   Gaps fixed (non-progressing loops = hang on untrusted /
   narrow-terminal input):
   - sidebar: wrap/wrap_chars hard-split via truncate, which
     returns "" for a grapheme wider than the row (CJK title or
     todo content in the 1-cell inner width of a narrow overlay
     sidebar, terminal <= 10 cols), so the split recursed on the
     same text forever. The wide grapheme now takes its own row.
   - diff: split_hunk_rows spun forever on a hunk body line with
     no diff prefix (junk in an untrusted tool patch): the +/-
     run consumed nothing. It now counts as one context row,
     matching split_diff_lines rendering such a line in both
     columns.

   Rescanned, already matching: sidebar context/limit/mcp/todo/
   footer sections + onboarding gate (height >= 22), toggle
   session-route only; diff split_added/split_hunks header
   strictness, gutter last_line, file-tree build/flatten/
   collapse-chain/move; mini verbosity presets/cycle/nearest,
   exit/new/compact words, form unsupported order, queue
   submit/can-queue; form initial/selected/rows/custom/
   toggle/set-custom. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par445: " ^ name)

let () =
  (* sidebar wrap: wide grapheme in a 1-cell row terminates *)
  check "wrap cjk width1"
    (Tui_sidebar.wrap 1 "\u{4e2d}\u{6587}a"
     = [ "\u{4e2d}"; "\u{6587}"; "a" ]);
  check "wrap single cjk width1"
    (Tui_sidebar.wrap 1 "\u{4e2d}" = [ "\u{4e2d}" ]);
  check "wrap cjk word after ascii width2"
    (Tui_sidebar.wrap 2 "ab \u{4e2d}\u{6587}"
     = [ "ab"; "\u{4e2d}"; "\u{6587}" ]);
  check "wrap ascii unchanged"
    (Tui_sidebar.wrap 5 "hello world" = [ "hello"; "world" ]);
  check "wrap_chars cjk width1"
    (Tui_sidebar.wrap_chars 1 "a\u{4e2d}b" = [ "a"; "\u{4e2d}"; "b" ]);
  check "wrap_chars cjk title width1"
    (Tui_sidebar.wrap_chars 1 "\u{4e2d}\u{6587}"
     = [ "\u{4e2d}"; "\u{6587}" ]);
  (* narrow overlay sidebar renders (title + todo) at width 10:
     todo inner = 10-5-4 = 1, title wrap width = max 1 (10-7) *)
  let sidebar =
    Tui_sidebar.create_sidebar ~title:"\u{4e2d}\u{6587}\u{6807}\u{9898}"
      ~todos:
        [
          {
            Tui_sidebar.content = "\u{4e2d}\u{6587}\u{5f85}\u{529e}";
            status = Tui_sidebar.Pending;
          };
        ]
      ~color_enabled:false ()
  in
  let lines =
    Tui_sidebar.render_sidebar ~color:false ~width:10 ~height:30 sidebar
  in
  check "narrow sidebar renders rows" (List.length lines = 30);
  let lines8 =
    Tui_sidebar.render_sidebar ~color:false ~width:8 ~height:30 sidebar
  in
  check "width8 sidebar renders rows" (List.length lines8 = 30);
  (* diff split_hunk_rows: junk line counts one context row *)
  check "hunk rows junk line"
    (Tui_util.split_hunk_rows "@@ -1,3 +1,3 @@\n a\njunk\n+b\n" = 3);
  check "hunk rows junk between runs"
    (Tui_util.split_hunk_rows "@@ -1,4 +1,4 @@\n-a\n+b\nxyz\n-c\n+d\n" = 3);
  check "hunk rows normal unchanged"
    (Tui_util.split_hunk_rows
       "@@ -1,2 +1,2 @@\n\n-a\n+b\n\\ No newline at end of file"
     = 2);
  (match
     Tui_util.split_patch_hunks
       "@@ -1,2 +1,2 @@\njunk\n a\n@@ -5,1 +5,1 @@\n b\n"
   with
   | [ first; second ] ->
       check "split hunks junk rows" (first.hunk_rows = Some 2);
       check "split hunks second rows" (second.hunk_rows = Some 1)
   | _ -> check "split hunks shape" false);
  print_endline "par445 ok"
