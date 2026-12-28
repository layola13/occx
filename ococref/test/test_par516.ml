(* par516: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI util/diff.ts splitPatchHunks, component/patch-diff.tsx
   hunk header row, util/{locale,collapse-tool-output,filetype,
   tool-display}.ts, context/thinking.ts reasoningSummary,
   routes/session/message-parts.tsx; original read as text only,
   never compiled or run).

   Gap fixed: splitPatchHunks computes the header field as
   patch.slice(start, lineEnd === -1 ? end : lineEnd) where
   lineEnd = patch.indexOf("\n", start) over the WHOLE patch.
   par512 made a header after a bare LineTerminator (\r, U+2028,
   U+2029) start a new hunk, but the port still cut the previous
   hunk's header field at that hunk's own end.  When the next
   header follows a bare LineTerminator before any \n, the
   original's header field runs through the separator and the
   whole next header, up to the \n after it -- and patch-diff
   prints that field above every hunk after the first, so a
   second hunk followed the same way showed a truncated header
   row.  Only a patch with no later \n at all falls back to the
   hunk end.  Hunk patch/rows were already right and stay so.

   Rescanned without a further provable gap: locale
   number/truncate family, collapse-tool-output budgets and
   shell command wrap, filetype table/extname, tool-display
   summaries and URL shortening, reasoningSummary title/body
   trim edges, reasoningContent first-[REDACTED] strip, duration
   thresholds.  A few of those edges are pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par516: " ^ name)

let ls = "\xe2\x80\xa8" (* U+2028 *)
let ps = "\xe2\x80\xa9" (* U+2029 *)

let () =
  let hunks = Tui_util.split_patch_hunks in
  (* --- header field runs through a \r-separated next header --- *)
  check "header through CR next header"
    (match hunks "@@ -1 +1 @@\r@@ -5 +5 @@\n+b\n" with
     | [ first; second ] ->
         first.Tui_util.hunk_header = Some "@@ -1 +1 @@\r@@ -5 +5 @@"
         && first.Tui_util.hunk_patch = "@@ -1 +1 @@\r"
         && first.Tui_util.hunk_rows = Some 0
         && second.Tui_util.hunk_header = Some "@@ -5 +5 @@"
         && second.Tui_util.hunk_patch = "@@ -5 +5 @@\n+b\n"
         && second.Tui_util.hunk_rows = Some 1
     | _ -> false);
  (* the visible case: a non-first hunk whose own successor is
     \r-separated gets the long header row patch-diff prints *)
  check "second header through CR third header"
    (match hunks "@@ -1 +1 @@\n-a\n@@ -5 +5 @@\r@@ -9 +9 @@\n+b\n" with
     | [ _; second; third ] ->
         second.Tui_util.hunk_header = Some "@@ -5 +5 @@\r@@ -9 +9 @@"
         && second.Tui_util.hunk_patch = "@@ -5 +5 @@\r"
         && third.Tui_util.hunk_header = Some "@@ -9 +9 @@"
     | _ -> false);
  check "header through LS next header"
    (match hunks ("@@ -1 +1 @@" ^ ls ^ "@@ -5 +5 @@\n+b\n") with
     | [ first; _ ] ->
         first.Tui_util.hunk_header
         = Some ("@@ -1 +1 @@" ^ ls ^ "@@ -5 +5 @@")
     | _ -> false);
  check "header through PS next header"
    (match hunks ("@@ -1 +1 @@" ^ ps ^ "@@ -5 +5 @@ tail\n+b\n") with
     | [ first; _ ] ->
         first.Tui_util.hunk_header
         = Some ("@@ -1 +1 @@" ^ ps ^ "@@ -5 +5 @@ tail")
     | _ -> false);
  (* two bare separators before the \n: the field runs through
     both following headers *)
  check "header through two CR headers"
    (match hunks "@@ -1 +1 @@\r@@ -5 +5 @@\r@@ -9 +9 @@\n+b\n" with
     | [ first; second; _ ] ->
         first.Tui_util.hunk_header
         = Some "@@ -1 +1 @@\r@@ -5 +5 @@\r@@ -9 +9 @@"
         && second.Tui_util.hunk_header = Some "@@ -5 +5 @@\r@@ -9 +9 @@"
     | _ -> false);
  (* no \n anywhere after: lineEnd === -1 falls back to hunk end *)
  check "header no newline falls back to hunk end"
    (match hunks "@@ -1 +1 @@\r@@ -5 +5 @@" with
     | [ first; second ] ->
         first.Tui_util.hunk_header = Some "@@ -1 +1 @@\r"
         && second.Tui_util.hunk_header = Some "@@ -5 +5 @@"
     | _ -> false);
  (* a \n before the next header still bounds the field, \r tail
     and all (par512 shapes unchanged) *)
  check "header bounded by own newline"
    (match hunks "@@ -1 +1 @@\rjunk\n@@ -5 +5 @@\n+b\n" with
     | [ first; _ ] -> first.Tui_util.hunk_header = Some "@@ -1 +1 @@\rjunk"
     | _ -> false);
  check "header plain hunks unchanged"
    (match hunks "@@ -1,2 +1,2 @@ fn\n-a\n+b\n@@ -5 +5 @@\n c\n" with
     | [ first; second ] ->
         first.Tui_util.hunk_header = Some "@@ -1,2 +1,2 @@ fn"
         && second.Tui_util.hunk_header = Some "@@ -5 +5 @@"
         && first.Tui_util.hunk_rows = Some 1
         && second.Tui_util.hunk_rows = Some 1
     | _ -> false)

(* --- pinned, already matching --- *)
let () =
  (* locale.ts number thresholds *)
  check "number plain" (Tui_util.locale_number 999. = "999");
  check "number K" (Tui_util.locale_number 1000. = "1.0K");
  check "number M threshold" (Tui_util.locale_number 999950. = "1.0M");
  check "number just under M" (Tui_util.locale_number 999949. = "999.9K");
  (* collapse-tool-output.ts: last visible line gains the ellipsis
     before the char budget is applied *)
  check "collapse lines ellipsis"
    (Tui_util.collapse_tool_output "a\nb\nc" 2 100 = ("a\nb…", true));
  check "collapse fits" (Tui_util.collapse_tool_output "a\nb" 2 100 = ("a\nb", false));
  check "collapse chars ellipsis"
    (Tui_util.collapse_tool_output "abcdef" 10 3 = ("ab…", true));
  (* thinking.ts reasoningSummary: body is trimEnd only, extra
     blank lines after the title block stay *)
  check "reasoning summary body keeps leading blank"
    (Tui_message.reasoning_summary "**Title**\n\n\nbody  "
     = (Some "Title", "\nbody"));
  check "reasoning summary no blank no title"
    (Tui_message.reasoning_summary "**Title**\nbody"
     = (None, "**Title**\nbody"));
  check "reasoning summary streaming title only"
    (Tui_message.reasoning_summary "**Title**" = (Some "Title", ""));
  (* message-parts.tsx reasoningContent: first [REDACTED] only *)
  check "redacted first only"
    (Tui_message.reasoning_content "[REDACTED] x [REDACTED]"
     = "x [REDACTED]")
