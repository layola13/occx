(* par520: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/index.tsx TurnTokenUsage, message-parts,
   grouping/{session,tree}.ts, activity-summary.ts, find.ts,
   component/patch-diff.tsx, util/{diff,collapse-tool-output,
   tool-display,locale}.ts, component/media/model.ts; original
   read as text only, never compiled or run).

   Gap fixed: TurnTokenUsage prints token counts with
   Number.toLocaleString(), which rounds the exact binary
   value to at most 3 fraction digits (half-expand).  The port
   pre-scaled by 1000 in double before rounding, which flipped
   near-tie values (2.6755 is below the tie and prints 2.675,
   the port printed 2.676; the double just under 0.0005 prints
   0, the port printed 0.001), corrupted the fraction once the
   scaled value passed 2^53 (1e15 + 0.5 printed .512 for .5),
   and overflowed to the literal "inf" past ~1.8e305 where Intl
   prints the full grouped digits.  locale_int now rounds the
   mantissa in exact Int64 arithmetic below 2^52 and prints
   the exact integer digits at and above it.

   Rescanned without a further provable gap: markdown block and
   inline edges (ATX/setext/hr forms, fence info/close rules,
   code-span space rules, entities and escapes, reference
   definitions rendering verbatim, GFM tables/autolinks/task
   lists, containers), tool rows (shell stopped/background,
   read range falsy edges, glob/grep zero counts, subagent
   label/cost, execute calls, todo/question/skill complete
   falsiness, generic summary), grouping paths, activity
   summary and busy labels, find parts/pattern, diff hunks and
   gutter digits, collapse budgets, and media collection.  A
   few of those edges are pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par520: " ^ name)

let md text =
  String.concat "\n"
    (Tui_message.markdown_lines ~color:false ~width:80 text)

let () =
  let locale = Tui_message.locale_int in
  (* --- exact-binary rounding, not pre-scaled rounding --- *)
  check "below tie stays down" (locale 2.6755 = "2.675");
  check "above tie rounds up" (locale 0.0005 = "0.001");
  check "double under tie stays zero"
    (locale (Float.next_after 0.0005 0.) = "0");
  check "exact tie expands" (locale 0.0625 = "0.063");
  check "exact tie expands 2" (locale 0.1875 = "0.188");
  check "fraction carry" (locale 0.9999 = "1");
  check "negative sub-thousandth" (locale (-0.0004) = "-0");
  check "negative zero" (locale (-0.) = "-0");
  check "grouped fraction" (locale 1234.5678 = "1,234.568");
  check "fraction past 2^53 scaled"
    (locale (1e15 +. 0.5) = "1,000,000,000,000,000.5");
  check "fraction at 1e13"
    (locale (1e13 +. 0.002) = "10,000,000,000,000.002");
  check "2^52 integer"
    (locale 4503599627370496. = "4,503,599,627,370,496");
  check "1e21 grouped" (locale 1e21 = "1,000,000,000,000,000,000,000");
  check "huge finite not inf"
    (locale 1e306
     = "1,000,000,000,000,000,017,216,064,596,736,454,828,831,087,825,013,238,982,328,892,017,892,380,671,244,575,047,987,920,451,875,459,594,568,606,138,861,698,291,060,311,049,225,532,948,520,696,938,805,711,440,650,122,628,514,669,428,460,356,992,624,968,028,329,550,689,224,175,284,346,730,060,716,088,829,214,255,439,694,630,119,794,546,505,512,415,617,982,143,262,670,862,918,816,362,862,119,154,749,127,262,208");
  check "huge negative" (locale (-1e306) = "-" ^ locale 1e306);
  check "nan" (locale Float.nan = "NaN");
  check "infinity" (locale Float.infinity = "\u{221e}");
  check "neg infinity" (locale Float.neg_infinity = "-\u{221e}");
  check "subnormal" (locale 5e-324 = "0");
  (* --- markdown edges probed in this lane --- *)
  check "atx closing sequence" (md "## foo ##  " = "foo");
  check "atx closing needs space" (md "## foo ## b" = "foo ## b");
  check "fence backtick in info is paragraph"
    (md "``` foo`bar\nbaz\n```" = "``` foo`bar baz");
  check "fence close with info stays open"
    (md "```\naaa\n``` foo" = "aaa\n``` foo");
  check "entity unknown verbatim, nul replaced"
    (md "&copy; &MadeUpEntity; &#0;"
     = "\u{00a9} &MadeUpEntity; \u{fffd}");
  check "ordered list interrupt only at 1"
    (md "foo\n2. bar" = "foo 2. bar" && md "foo\n1. bar" = "foo\n1. bar");
  check "table cell count mismatch is paragraph"
    (md "| a | b |\n| - |\n| 1 | 2 |" = "| a | b | | - | | 1 | 2 |");
  check "reference definition renders verbatim"
    (md "[bar][foo]\n\n[foo]: /url" = "bar\n\n[foo]: /url");
  check "task list capital X" (md "- [X] baz" = "- [x] baz");
  check "math stays text without plugin"
    (md "$x^2$ and $$y$$" = "$x^2$ and $$y$$");
  print_endline "par520 ok"
