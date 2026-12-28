(* par536: transcript/markdown/tool rescan vs opencode v2.6.6
   (source read as text only, never compiled or run: TS TUI
   routes/session/{message-parts,dialog-execute}.tsx,
   context/thinking.ts, util/{tool-display,collapse-tool-output,
   locale,diff,todo,path-format,marquee}.ts,
   component/{patch-diff,todo-item}.tsx, ui/file-path.tsx, and
   @opencode/util/{duration,execute-output}.ts).

   Gap fixed: DialogExecute's maxHeight is
   Math.max(3, Math.floor(height * 0.7) - 6); the 0.7 double is
   just below 7/10, so at terminal heights 90, 170 and 180 the
   product lands just under the integer (62.999...) and floors
   one below height * 70 / 100.  The integer form gave the
   execute dialog (and its page scroll step) one row too many
   at those heights.

   The other edges probed are pinned below: duration and
   locale-number boundaries, truncateMiddle budgets, marquee
   offsets over the gap and wide graphemes, collapse budgets,
   home/path formatting across drives and UNC shares,
   splitAddedPatch marker-only and leading-zero counts,
   execute-output JSON key order and number normalization, and
   markdown heading/list/emphasis forms. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par536: " ^ name)

(* --- dialog-execute maxHeight: floor(height * 0.7) --- *)

let () =
  check "execute max height ordinary heights"
    (Tui_screens.execute_max_height ~terminal_height:10 = 3
     && Tui_screens.execute_max_height ~terminal_height:20 = 8
     && Tui_screens.execute_max_height ~terminal_height:24 = 10
     && Tui_screens.execute_max_height ~terminal_height:30 = 15
     && Tui_screens.execute_max_height ~terminal_height:50 = 29
     && Tui_screens.execute_max_height ~terminal_height:100 = 64);
  check "execute max height 0.7 double floors below the integer"
    (Tui_screens.execute_max_height ~terminal_height:90 = 56
     && Tui_screens.execute_max_height ~terminal_height:170 = 112
     && Tui_screens.execute_max_height ~terminal_height:180 = 119)

(* --- duration / locale number boundaries --- *)

let () =
  check "duration boundaries"
    (Tui_message.duration_ms (-5) = "-5ms"
     && Tui_message.duration_ms 0 = "0ms"
     && Tui_message.duration_ms 999 = "999ms"
     && Tui_message.duration_ms 1000 = "1.0s"
     && Tui_message.duration_ms 59949 = "59.9s"
     && Tui_message.duration_ms 59950 = "60.0s"
     && Tui_message.duration_ms 59999 = "60.0s"
     && Tui_message.duration_ms 60000 = "1m 0s"
     && Tui_message.duration_ms 3599999 = "59m 59s"
     && Tui_message.duration_ms 3600000 = "1h 0m"
     && Tui_message.duration_ms 86399999 = "23h 59m"
     && Tui_message.duration_ms 86400000 = "1d 0h"
     && Tui_message.duration_ms 90061000 = "1d 1h");
  check "locale number boundaries"
    (Tui_util.locale_number (-1500.) = "-1500"
     && Tui_util.locale_number (-0.) = "0"
     && Tui_util.locale_number 1e-7 = "1e-7"
     && Tui_util.locale_number 999.9 = "999.9"
     && Tui_util.locale_number 1000. = "1.0K"
     && Tui_util.locale_number 999949. = "999.9K"
     && Tui_util.locale_number 999950. = "1.0M"
     && Tui_util.locale_number 999999. = "1.0M"
     && Tui_util.locale_number 1234567890. = "1234.6M"
     && Tui_util.locale_number Float.infinity = "InfinityM"
     && Tui_util.locale_number Float.nan = "NaN")

(* --- truncateMiddle / marquee --- *)

let () =
  check "truncate middle budgets"
    (Tui_util.truncate_middle "abcdef" 1 = "\u{2026}"
     && Tui_util.truncate_middle "abcdef" 2 = "a\u{2026}"
     && Tui_util.truncate_middle "abcdef" 3 = "a\u{2026}f"
     && Tui_util.truncate_middle "abcdef" 4 = "ab\u{2026}f"
     && Tui_util.truncate_middle "abcdef" 5 = "ab\u{2026}ef"
     && Tui_util.truncate_middle "abcdef" 6 = "abcdef"
     && Tui_util.truncate_middle
          "\u{1f600}\u{1f600}\u{1f600}" 5
        = "\u{1f600}\u{2026}\u{1f600}"
     && Tui_util.truncate_middle "a\u{301}bcdef" 4
        = "a\u{301}\u{2026}f");
  check "marquee offsets over the gap"
    (Tui_util.marquee_text "abcdef" 3 0 = "abc"
     && Tui_util.marquee_text "abcdef" 3 1 = "bcd"
     && Tui_util.marquee_text "abcdef" 3 6 = " \u{b7} "
     && Tui_util.marquee_text "abcdef" 3 7 = "\u{b7} a"
     && Tui_util.marquee_text "abcdef" 3 8 = " ab"
     && Tui_util.marquee_text "abcdef" 3 9 = "abc"
     && Tui_util.marquee_text "abcdef" 3 100 = "bcd"
     && Tui_util.marquee_text "ab" 5 3 = "ab");
  check "marquee wide grapheme cursor"
    (Tui_util.marquee_text "\u{4e2d}\u{6587}ab" 3 1 = "\u{6587}a"
     && Tui_util.marquee_text "\u{4e2d}\u{6587}ab" 3 2 = "\u{6587}a"
     && Tui_util.marquee_text "\u{4e2d}\u{6587}ab" 3 3 = "ab ")

(* --- collapse budgets --- *)

let () =
  check "collapse tool output budgets"
    (Tui_util.collapse_tool_output "a\nb\nc" 2 100
     = ("a\nb\u{2026}", true)
     && Tui_util.collapse_tool_output "abcdef" 5 3
        = ("ab\u{2026}", true)
     && Tui_util.collapse_tool_output "abc" 5 0 = ("\u{2026}", true)
     && Tui_util.collapse_tool_output "a\nb" 0 100 = ("", true)
     && Tui_util.collapse_tool_output
          "\u{1f600}\u{1f600}\u{1f600}" 5 2
        = ("\u{1f600}\u{2026}", true));
  check "collapse tail budgets"
    (Tui_util.collapse_tail "a\nb\nc\nd" 3 100
     = "(2 earlier lines)\nc\nd"
     && Tui_util.collapse_tail "aaaa\nbbbb\ncccc" 2 20
        = "(2 earlier lines)\ncc"
     && Tui_util.collapse_tail "a\nb" 1 100 = "(2 earlier lines)")

(* --- home / path formatting --- *)

let () =
  check "abbreviate home edges"
    (Tui_util.abbreviate_home ~home:"/home/u" "/home/u/..foo/x"
     = "~/..foo/x"
     && Tui_util.abbreviate_home ~home:"/home/u/" "/home/u/x" = "~/x"
     && Tui_util.abbreviate_home ~home:"C:\\Users\\Test"
          "c:\\users\\test\\proj"
        = "~/proj"
     && Tui_util.abbreviate_home ~home:"\\\\srv\\share\\u"
          "\\\\srv\\share\\u\\x"
        = "~/x");
  check "format path edges"
    (Tui_util.format_path ~base:"C:\\work\\proj"
       (Some "c:\\WORK\\proj\\src\\a.ts")
     = "src\\a.ts"
     && Tui_util.format_path ~base:"\\\\srv\\share\\proj"
          (Some "\\\\srv\\other\\x.ts")
        = "\\\\srv\\other\\x.ts"
     && Tui_util.format_path ~base:"/work/proj"
          (Some "/work/proj/..foo/a.ts")
        = "..foo/a.ts")

(* --- splitAddedPatch --- *)

let () =
  check "split added marker-only zero count is no chunks"
    (Tui_util.split_added_patch
       "@@ -0,0 +1,0 @@\n\\ No newline at end of file" 2
     = Some []);
  check "split added leading-zero count keeps prefix per chunk"
    (match
       Tui_util.split_added_patch
         "diff --git a/x b/x\n@@ -0,0 +1,003 @@\n+a\n+b\n+c\n" 2
     with
     | Some [ first; second ] ->
         first.Tui_util.patch
         = "diff --git a/x b/x\n@@ -0,0 +1,2 @@\n+a\n+b"
         && second.Tui_util.patch
            = "diff --git a/x b/x\n@@ -0,0 +3,1 @@\n+c"
         && first.Tui_util.rows = 2 && second.Tui_util.rows = 1
     | _ -> false)

(* --- execute-output JSON normalization --- *)

let () =
  let json input = fst (Tui_screens.format_execute_output input) in
  check "execute json duplicate and integer keys"
    (json "{\"b\":1,\"a\":2,\"b\":3}"
     = Some "{\n  \"b\": 3,\n  \"a\": 2\n}"
     && json "{\"2\":\"b\",\"10\":\"j\",\"1\":\"a\",\"x\":1}"
        = Some
            "{\n  \"1\": \"a\",\n  \"2\": \"b\",\n  \"10\": \"j\",\n  \
             \"x\": 1\n}"
     && json "{\"__proto__\":1,\"a\":2}"
        = Some "{\n  \"__proto__\": 1,\n  \"a\": 2\n}");
  check "execute json number normalization"
    (json "{\"a\":-0,\"b\":1e-7,\"c\":1e400}"
     = Some "{\n  \"a\": 0,\n  \"b\": 1e-7,\n  \"c\": null\n}"
     && json "{\"a\":1} " = Some "{\n  \"a\": 1\n}");
  check "execute warnings section with empty result"
    (Tui_screens.format_execute_output "\n\nLogs:\nhi"
     = (None, Some "Logs:\nhi"))

(* --- markdown forms --- *)

let md text =
  String.concat "\n"
    (Tui_message.markdown_lines ~color:false ~width:80 text)

let () =
  check "heading needs a space"
    (md "#5 bolt" = "#5 bolt" && md "#hashtag" = "#hashtag");
  check "ordered list marker width"
    (md "0. zero\n1. one" = "0. zero\n1. one"
     && md "123456789. nine" = "123456789. nine"
     && md "1234567890. ten" = "1234567890. ten");
  check "quote heading and nested emphasis"
    (md "># head" = "\u{2502} head"
     && md "*a **b** c*" = "a b c"
     && md "**a *b* c**" = "a b c"
     && md "~~a ~b~ c~~" = "a b c");
  check "reference forms keep definitions verbatim"
    (md "[a][b]\n\n[b]: /url" = "a\n\n[b]: /url"
     && md "![a][b]\n\n[b]: /img.png" = "a\n\n[b]: /img.png");
  print_endline "par536 ok"
