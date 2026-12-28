(* par452: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI util/diff.ts, component/patch-diff.tsx,
   routes/session/{index,message-parts}.tsx, context/thinking.ts,
   util/{tool-display,collapse-tool-output,locale}.ts,
   activity-summary.ts; original read as text only, never
   compiled or run).

   Authority note (par444/par448): where cli-rs differs from the
   TS TUI, TS is the shipped surface and wins.  Two cli-rs-based
   divergences remained in the patch/diff body:

   - splitAddedPatch (util/diff.ts): the first line matching
     /^@@ -0,0 \+1,(\d+) @@[^\n]*\n/m decides.  par433 adopted
     cli-rs ui/diff.rs, where the first "@@ -0,0 +1," line blocks
     a later clean header and the count accepts a leading '+'.
     Aligned to TS: malformed earlier headers are skipped, the
     count is \d+ only and a JS Number (overflow never equals the
     body length).  par433's stale checks now assert TS behavior.
   - PatchDiff gutter minDigits (patch-diff.tsx): widest
     start+count-1 over /^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/
     headers, floored at 1, width = String(JS Number).length.
     par437 adopted cli-rs last_line (signed ranges widen, junk
     drops, i64 wraps).  Aligned to TS as diff_gutter_digits:
     signed/junk headers do not widen, a huge end prints in
     exponent form (1e+21 is five cells), Infinity is eight.
     par437's stale checks now assert TS behavior.

   Rescanned without further provable gaps: reasoningContent
   first-[REDACTED] strip + reasoningSummary title/body,
   Locale.duration thresholds, collapseToolOutput /
   collapseShellOutput budgets (code-point counts, tail label),
   ShellDisplay background-output hiding, activitySummary
   counts/busy labels.  Leftover: splitRows on a junk body line
   spins forever in TS; ococ counts it as one context row
   (deliberate anti-hang divergence, unchanged). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par452: " ^ name)

(* --- splitAddedPatch: first regex match decides --- *)

let () =
  let split = Tui_util.split_added_patch in
  let later = "@@ -0,0 +1,1 @@\n+x\n" in
  check "malformed earlier header skipped, prefix kept"
    (match split ("@@ -0,0 +1,x @@\n" ^ later) 10 with
     | Some [ chunk ] ->
         chunk.Tui_util.rows = 1
         && chunk.Tui_util.patch
            = "@@ -0,0 +1,x @@\n@@ -0,0 +1,1 @@\n+x"
     | _ -> false);
  check "plus count never matches"
    (split "@@ -0,0 +1,+2 @@\n+x\n+y\n" 10 = None);
  check "header needs terminating newline"
    (split "@@ -0,0 +1,1 @@" 10 = None);
  check "header tail junk allowed"
    (match split "@@ -0,0 +1,2 @@ func\n+x\n+y\n" 10 with
     | Some [ chunk ] -> chunk.Tui_util.rows = 2
     | _ -> false);
  check "count zero marker only"
    (split "@@ -0,0 +1,0 @@\n\\ No newline at end of file" 10
     = Some []);
  check "count zero empty body is one blank line"
    (split "@@ -0,0 +1,0 @@\n" 10 = None);
  check "overflowing count never equals body"
    (split "@@ -0,0 +1,99999999999999999999999 @@\n+x\n" 10 = None);
  check "chunking and marker on last chunk"
    (match
       split
         "@@ -0,0 +1,3 @@\n+a\n+b\n+c\n\\ No newline at end of file"
         2
     with
     | Some [ first; second ] ->
         first.Tui_util.patch = "@@ -0,0 +1,2 @@\n+a\n+b"
         && second.Tui_util.patch
            = "@@ -0,0 +3,1 @@\n+c\n\\ No newline at end of file"
     | _ -> false)

(* --- PatchDiff gutter minDigits --- *)

let () =
  let digits = Tui_util.diff_gutter_digits in
  check "no header floor" (digits "plain\n+x\n" = 1);
  check "widest end both sides"
    (digits "@@ -10,5 +1,2 @@\n x\n@@ -1 +100,1 @@\n+y\n" = 3);
  check "count defaults to one" (digits "@@ -9 +10 @@\n" = 2);
  check "zero range floors at one" (digits "@@ -0,0 +1,0 @@\n" = 1);
  check "signed range does not widen"
    (digits "@@ -+1000 +1 @@\n+x\n" = 1);
  check "junk count drops header"
    (digits "@@ -1000,5x +1 @@\n" = 1);
  check "huge end plain digits"
    (digits "@@ -99999999999999999999 +1 @@\n" = 21);
  check "exponent form width"
    (digits "@@ -1000000000000000000000 +1 @@\n" = 5);
  check "infinity width"
    (digits
       ("@@ -" ^ String.make 400 '9' ^ " +1 @@\n")
     = 8);
  (* the rendered gutter follows: a clean wide header pads rows *)
  let rows =
    Tui_message.diff_lines ~color:false ~width:40
      "@@ -1,2 +3,999 @@\n x\n+y\n"
  in
  check "rendered gutter three digits"
    (List.exists
       (fun row ->
         String.length row >= 5 && String.sub row 0 5 = "    3")
       rows)
