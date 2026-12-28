(* par512: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI util/diff.ts, component/patch-diff.tsx,
   util/{locale,collapse-tool-output,filetype,tool-display}.ts,
   component/media/{model,source,zoom}.ts, plugin/markdown.ts;
   original read as text only, never compiled or run).

   Gap fixed: the three hunk-header regexes --
   splitAddedPatch /^@@ -0,0 \+1,(\d+) @@[^\n]*\n/m,
   splitPatchHunks /^@@ -\d+(?:,\d+)? \+\d+(?:,\d+)? @@.*$/gm and
   the PatchDiff gutter /^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/gm
   -- all carry the m flag, so ^ matches after every JS
   LineTerminator (\n, \r, U+2028, U+2029), not only after \n.
   The port split the patch on \n and only tried \n-line starts:
   a header after a bare \r or a line/paragraph separator inside
   one \n-line was invisible -- splitAddedPatch returned None
   instead of chunking with the \r prefix kept verbatim,
   splitPatchHunks kept one hunk instead of two, and the gutter
   never widened for such a header.  Other JS whitespace (VT, FF,
   NBSP, NEL) is not a LineTerminator and starts no header.

   Rescanned without a further provable gap: locale
   titlecase/truncate family, collapse-tool-output budgets,
   filetype table/extname, tool-display summaries, media
   model/source/zoom, markdown renderer last-wins.  A few of
   those edges are pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par512: " ^ name)

let ls = "\xe2\x80\xa8" (* U+2028 *)
let ps = "\xe2\x80\xa9" (* U+2029 *)
let nbsp = "\xc2\xa0" (* U+00A0, whitespace but no LineTerminator *)
let nel = "\xc2\x85" (* U+0085, likewise *)

let () =
  let split = Tui_util.split_added_patch in
  (* --- splitAddedPatch: header after a bare LineTerminator --- *)
  check "added header after CR, prefix verbatim"
    (match split "junk\r@@ -0,0 +1,1 @@\n+x\n" 10 with
     | Some [ chunk ] ->
         chunk.Tui_util.patch = "junk\r@@ -0,0 +1,1 @@\n+x"
         && chunk.Tui_util.rows = 1
     | _ -> false);
  check "added header after LS"
    (match split ("junk" ^ ls ^ "@@ -0,0 +1,2 @@\n+x\n+y") 10 with
     | Some [ chunk ] ->
         chunk.Tui_util.patch
         = "junk" ^ ls ^ "@@ -0,0 +1,2 @@\n+x\n+y"
     | _ -> false);
  check "added header after PS, chunked"
    (match split ("@@ -0,0 +1,x @@" ^ ps ^ "@@ -0,0 +1,2 @@\n+x\n+y") 1 with
     | Some [ first; second ] ->
         first.Tui_util.patch
         = "@@ -0,0 +1,x @@" ^ ps ^ "@@ -0,0 +1,1 @@\n+x"
         && second.Tui_util.patch
            = "@@ -0,0 +1,x @@" ^ ps ^ "@@ -0,0 +2,1 @@\n+y"
     | _ -> false);
  check "added malformed header then CR header"
    (match split "@@ -0,0 +1,x @@\r@@ -0,0 +1,1 @@\n+x" 10 with
     | Some [ chunk ] ->
         chunk.Tui_util.patch
         = "@@ -0,0 +1,x @@\r@@ -0,0 +1,1 @@\n+x"
     | _ -> false);
  (* [^\n]* tail swallows a \r and what follows it *)
  check "added header tail crosses CR"
    (match split "@@ -0,0 +1,1 @@ fn\rjunk\n+x" 10 with
     | Some [ chunk ] -> chunk.Tui_util.rows = 1
     | _ -> false);
  (* non-LineTerminator whitespace starts no header *)
  check "added no header after VT"
    (split "junk\x0b@@ -0,0 +1,1 @@\n+x" 10 = None);
  check "added no header after FF"
    (split "junk\x0c@@ -0,0 +1,1 @@\n+x" 10 = None);
  check "added no header after NBSP"
    (split ("junk" ^ nbsp ^ "@@ -0,0 +1,1 @@\n+x") 10 = None);
  check "added no header after NEL"
    (split ("junk" ^ nel ^ "@@ -0,0 +1,1 @@\n+x") 10 = None);
  check "added plain header still chunks"
    (match split "@@ -0,0 +1,2 @@\n+x\n+y\n" 10 with
     | Some [ chunk ] -> chunk.Tui_util.rows = 2
     | _ -> false);

  (* --- splitPatchHunks --- *)
  let hunks = Tui_util.split_patch_hunks in
  check "hunks second header after CR"
    (match hunks "@@ -1 +1 @@\n-a\r@@ -5 +5 @@\n+b\n" with
     | [ first; second ] ->
         first.Tui_util.hunk_header = Some "@@ -1 +1 @@"
         && first.Tui_util.hunk_patch = "@@ -1 +1 @@\n-a\r"
         && first.Tui_util.hunk_rows = Some 1
         && second.Tui_util.hunk_header = Some "@@ -5 +5 @@"
         && second.Tui_util.hunk_patch = "@@ -5 +5 @@\n+b\n"
         && second.Tui_util.hunk_rows = Some 1
     | _ -> false);
  check "hunks prefix before CR header kept on every hunk"
    (match hunks "junk\r@@ -1 +1 @@\n-a\n@@ -5 +5 @@\n+b\n" with
     | [ first; second ] ->
         first.Tui_util.hunk_patch = "junk\r@@ -1 +1 @@\n-a\n"
         && second.Tui_util.hunk_patch = "junk\r@@ -5 +5 @@\n+b\n"
     | _ -> false);
  check "hunks second header after LS"
    (match
       hunks ("@@ -1 +1 @@\n-a" ^ ls ^ "@@ -5 +5 @@\n+b\n")
     with
     | [ _; second ] ->
         second.Tui_util.hunk_header = Some "@@ -5 +5 @@"
     | _ -> false);
  check "hunks second header after PS"
    (match
       hunks ("@@ -1 +1 @@\n-a" ^ ps ^ "@@ -5 +5 @@\n+b\n")
     with
     | [ _; second ] ->
         second.Tui_util.hunk_header = Some "@@ -5 +5 @@"
     | _ -> false);
  (* .* stops at the \r and $ sits before it: the first header
     still matches, and its header field runs to the \n *)
  check "hunks header tail stops at CR for the match only"
    (match hunks "@@ -1 +1 @@\rjunk\n@@ -5 +5 @@\n x\n" with
     | [ first; _ ] ->
         first.Tui_util.hunk_header = Some "@@ -1 +1 @@\rjunk"
         && first.Tui_util.hunk_patch = "@@ -1 +1 @@\rjunk\n"
     | _ -> false);
  check "hunks no header after NBSP"
    (match
       hunks ("@@ -1 +1 @@\n-a" ^ nbsp ^ "@@ -5 +5 @@\n+b\n")
     with
     | [ only ] -> only.Tui_util.hunk_header = None
     | _ -> false);
  check "hunks CRLF headers"
    (match hunks "@@ -1 +1 @@\r\n-a\r\n@@ -5 +5 @@\r\n+b\r\n" with
     | [ first; second ] ->
         first.Tui_util.hunk_header = Some "@@ -1 +1 @@\r"
         && second.Tui_util.hunk_header = Some "@@ -5 +5 @@\r"
     | _ -> false);

  (* --- PatchDiff gutter minDigits --- *)
  let digits = Tui_util.diff_gutter_digits in
  check "gutter header after CR widens"
    (digits "junk\r@@ -100 +1 @@\n+x\n" = 3);
  check "gutter header after LS widens"
    (digits ("junk" ^ ls ^ "@@ -1 +1000 @@\n+x\n") = 4);
  check "gutter header after PS widens"
    (digits ("junk" ^ ps ^ "@@ -1,99 +1 @@\n+x\n") = 2);
  check "gutter no header after VT"
    (digits "junk\x0b@@ -100 +1 @@\n+x\n" = 1);
  check "gutter no header after NBSP"
    (digits ("junk" ^ nbsp ^ "@@ -100 +1 @@\n+x\n") = 1);
  check "gutter plain header unchanged"
    (digits "@@ -10,5 +1,2 @@\n x\n" = 2);

  (* --- rescanned, already matching --- *)
  check "markdown crlf paragraph"
    (Tui_message.markdown_lines ~color:false ~width:80 "a\r\nb"
     = [ "a b" ]);
  check "collapse tool output tail label"
    (Tui_util.collapse_shell_output "" "1\n2\n3" 2 100
     = ("", "(2 earlier lines)\n3", true));
  check "filetype react collapses to typescript"
    (Tui_util.filetype (Some "x.tsx") = Some "typescript");
  print_endline "par512 ok"
