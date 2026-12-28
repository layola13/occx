(* par540: transcript/markdown/tool rescan vs opencode v2.6.6
   (source read as text only, never compiled or run: TS TUI
   routes/session/{index,message-parts,group-view,
   activity-summary,dialog-execute}.tsx/ts, context/thinking.ts,
   util/{tool-display,collapse-tool-output,locale,diff,todo,
   path-format,marquee}.ts, component/{patch-diff,todo-item}.tsx,
   ui/file-path.tsx, and @opencode/util/{duration,
   execute-output,session-turn}.ts).

   Gap fixed: DialogExecute sizes its scrollbox from
   wrappedRows, a UTF-16 char-count estimate
   (ceil(line.length / width) per line), not from the rendered
   rows.  The replica sized it from the rendered content
   height, so wide CJK code (one UTF-16 unit, two cells) opened
   the dialog a row taller than the original per wrapped line,
   and combining-heavy code opened it shorter.  The height now
   follows the estimate: width floored at 20, plain output at
   the full inner width, JSON and its Warnings/Logs rest at the
   guttered code width, capped by maxHeight.

   The other edges probed are pinned below: reasoning summary
   title/body splits, web-search provider casing, titlecase
   word boundaries, locale-number signs, truncateMiddle tiny
   budgets, marquee separator parts, collapse tail labels,
   execute-output section splits, subagent model labels, and
   home/path formatting. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par540: " ^ name)

let repeat n s =
  let buf = Buffer.create (n * String.length s) in
  for _ = 1 to n do
    Buffer.add_string buf s
  done;
  Buffer.contents buf

(* --- dialog-execute wrappedRows / height estimate --- *)

let () =
  check "wrapped rows empty and blank lines"
    (Tui_screens.execute_wrapped_rows None 10 = 0
     && Tui_screens.execute_wrapped_rows (Some "") 10 = 0
     && Tui_screens.execute_wrapped_rows (Some "\n") 10 = 2
     && Tui_screens.execute_wrapped_rows (Some "a\n\nb") 10 = 3);
  check "wrapped rows ceil per line"
    (Tui_screens.execute_wrapped_rows (Some (repeat 90 "a")) 90 = 1
     && Tui_screens.execute_wrapped_rows (Some (repeat 91 "a")) 90 = 2
     && Tui_screens.execute_wrapped_rows
          (Some (repeat 90 "a" ^ "\n" ^ repeat 91 "b"))
          90
        = 3);
  (* line.length counts UTF-16 units: CJK is one unit but two
     cells, an astral emoji is two units, a combining mark is
     its own unit *)
  check "wrapped rows utf16 units not cells"
    (Tui_screens.execute_wrapped_rows (Some (repeat 90 "\u{4e2d}")) 90
     = 1
     && Tui_screens.execute_wrapped_rows (Some (repeat 46 "\u{1f600}")) 90
        = 2
     && Tui_screens.execute_wrapped_rows
          (Some (repeat 46 "e\u{301}"))
          90
        = 2)

let height ?(terminal_width = 100) ?(terminal_height = 30) ?(digits = 1)
    ~code ~output () =
  Tui_screens.execute_dialog_height ~terminal_width ~terminal_height
    ~digits ~code ~output

let () =
  check "execute height waiting rows"
    (height ~code:None ~output:None () = 7
     && height ~code:(Some "") ~output:(Some "") () = 7);
  check "execute height code estimate not rendered rows"
    (height ~code:(Some (repeat 90 "a")) ~output:(Some "done") () = 7
     && height ~code:(Some (repeat 90 "\u{4e2d}"))
          ~output:(Some "done") ()
        = 7
     && height ~code:(Some (repeat 91 "a")) ~output:(Some "done") () = 8);
  (* plain output estimates at the full inner width (92 at a
     100-wide terminal), not the guttered code width (90) *)
  check "execute height plain output full width"
    (height ~code:(Some "x") ~output:(Some (repeat 91 "o")) () = 7
     && height ~code:(Some "x") ~output:(Some (repeat 93 "o")) () = 8);
  check "execute height json and rest at code width"
    (height ~code:(Some "x") ~output:(Some "{\"a\":1}") () = 9
     && height ~code:(Some "x")
          ~output:(Some "{\"a\":1}\n\nLogs:\nhello") ()
        = 11
     && height ~code:(Some "x")
          ~output:(Some "{\"a\":1}\n\nWarnings:\nw") ()
        = 11);
  (* estimate width floors at 20: at a 24-wide terminal the
     code width is 18, not 14 *)
  check "execute height estimate width floor"
    (height ~terminal_width:24 ~code:(Some (repeat 17 "a"))
       ~output:(Some "done") ()
     = 7
     && height ~terminal_width:24 ~code:(Some (repeat 19 "a"))
          ~output:(Some "done") ()
        = 8);
  check "execute height digits widen gutter"
    (height ~digits:3 ~code:(Some (repeat 88 "a"))
       ~output:(Some "done") ()
     = 7
     && height ~digits:3 ~code:(Some (repeat 89 "a"))
          ~output:(Some "done") ()
        = 8);
  check "execute height capped by max height"
    (height ~terminal_height:10
       ~code:(Some (repeat 40 "line\n")) ~output:(Some "done") ()
     = 3
     && height ~terminal_height:30
          ~code:(Some (repeat 40 "line\n")) ~output:(Some "done") ()
        = 15)

(* --- reasoning summary (context/thinking.ts) --- *)

let () =
  check "reasoning summary title and body"
    (Tui_message.reasoning_summary "**Inspecting**\n\nBody text"
     = (Some "Inspecting", "Body text")
     && Tui_message.reasoning_summary "**Inspecting**"
        = (Some "Inspecting", "")
     && Tui_message.reasoning_summary "  **T**\r\n\r\nB  "
        = (Some "T", "B"));
  check "reasoning summary no title forms"
    (Tui_message.reasoning_summary "**T**\nBody"
     = (None, "**T**\nBody")
     && Tui_message.reasoning_summary "**a*b**\n\nBody"
        = (None, "**a*b**\n\nBody")
     && Tui_message.reasoning_summary "****\n\nBody"
        = (None, "****\n\nBody")
     && Tui_message.reasoning_summary "plain" = (None, "plain"));
  check "reasoning summary body keeps leading blank"
    (Tui_message.reasoning_summary "**T**\n\n\nBody"
     = (Some "T", "\nBody"));
  check "reasoning content strips first redacted only"
    (Tui_message.reasoning_content "a [REDACTED] b [REDACTED] c"
     = "a  b [REDACTED] c"
     && Tui_message.reasoning_content "  [REDACTED]  " = "")

(* --- tool display labels --- *)

let () =
  check "web search provider name"
    (Tui_message.web_search_provider_name None = ""
     && Tui_message.web_search_provider_name (Some "") = ""
     && Tui_message.web_search_provider_name (Some "opencode")
        = "OpenCode"
     && Tui_message.web_search_provider_name (Some "exa") = "Exa"
     && Tui_message.web_search_provider_name (Some "\u{df}eta")
        = "SSeta");
  check "subagent model label"
    (Tui_message.subagent_model_label None [] = None
     && Tui_message.subagent_model_label (Some "") [] = None
     && Tui_message.subagent_model_label (Some "openai/gpt-x#high") []
        = Some "openai/gpt-x (high)"
     && Tui_message.subagent_model_label (Some "openai/gpt-x#high#extra")
          []
        = Some "openai/gpt-x (high)"
     && Tui_message.subagent_model_label (Some "openai/gpt-x#") []
        = Some "openai/gpt-x"
     && Tui_message.subagent_model_label (Some "#high") []
        = Some " (high)"
     && Tui_message.subagent_model_label (Some "#") [] = None
     && Tui_message.subagent_model_label (Some "p/m")
          [ ("p", "m", "Model M") ]
        = Some "Model M")

(* --- locale helpers --- *)

let () =
  check "titlecase word boundaries"
    (Tui_util.titlecase "hello world" = "Hello World"
     && Tui_util.titlecase "foo_bar baz-qux" = "Foo_bar Baz-Qux"
     && Tui_util.titlecase "2fast 4u" = "2fast 4u"
     && Tui_util.titlecase "\u{e9}clair" = "\u{e9}Clair"
     && Tui_util.titlecase "" = "");
  check "locale number signs and thresholds"
    (Tui_util.locale_number (-1500.) = "-1500"
     && Tui_util.locale_number 999. = "999"
     && Tui_util.locale_number 1000. = "1.0K"
     && Tui_util.locale_number 999949. = "999.9K"
     && Tui_util.locale_number 999950. = "1.0M"
     && Tui_util.locale_number 0.5 = "0.5");
  check "truncate middle tiny budgets"
    (Tui_util.truncate_middle "abcdef" 0 = ""
     && Tui_util.truncate_middle "abcdef" 1 = "\u{2026}"
     && Tui_util.truncate_middle "abcdef" 2 = "a\u{2026}"
     && Tui_util.truncate_middle "abcdef" 3 = "a\u{2026}f"
     && Tui_util.truncate_middle "abc" 3 = "abc"
     && Tui_util.truncate_middle "abcdef" 5 = "ab\u{2026}ef")

(* --- marquee --- *)

let () =
  let parts = Tui_util.marquee_text_parts "abcdef" 4 0 in
  check "marquee offset zero takes width"
    (List.map (fun (p : Tui_util.marquee_part) -> p.value) parts
     = [ "a"; "b"; "c"; "d" ]
     && List.for_all
          (fun (p : Tui_util.marquee_part) -> not p.separator)
          parts);
  check "marquee fits whole"
    (Tui_util.marquee_text "abc" 5 3 = "abc"
     && Tui_util.marquee_overflows "abc" 5 = false
     && Tui_util.marquee_overflows "abcdef" 5 = true
     && Tui_util.marquee_cycle_width "abc" = 6);
  (* offset into the gap: the middle dot is the separator *)
  let parts = Tui_util.marquee_text_parts "abcdef" 4 6 in
  check "marquee gap separator flag"
    (List.map
       (fun (p : Tui_util.marquee_part) -> (p.value, p.separator))
       parts
     = [ (" ", false); ("\u{b7}", true); (" ", false); ("a", false) ])

(* --- collapse budgets --- *)

let () =
  check "collapse tool output lines"
    (Tui_util.collapse_tool_output "a\nb\nc" 2 100 = ("a\nb\u{2026}", true)
     && Tui_util.collapse_tool_output "a\nb" 2 100 = ("a\nb", false)
     && Tui_util.collapse_tool_output "abcdef" 2 3 = ("ab\u{2026}", true));
  check "collapse tail label"
    (Tui_util.collapse_tail "a\nb\nc\nd" 2 100
     = "(3 earlier lines)\nd"
     && Tui_util.collapse_tail "a\nb" 1 100 = "(2 earlier lines)"
     && Tui_util.collapse_tail "a\nb" 5 100 = "a\nb");
  check "collapse shell output empty command tail"
    (Tui_util.collapse_shell_output "" "a\nb\nc\nd" 2 100
     = ("", "(3 earlier lines)\nd", true)
     && Tui_util.collapse_shell_output "ls" "" 10 100
        = ("ls", "", false))

(* --- execute output sections --- *)

let () =
  check "format execute output plain"
    (Tui_screens.format_execute_output "hello" = (None, None)
     && Tui_screens.format_execute_output "hello\n\nLogs:\nx"
        = (None, Some "Logs:\nx"));
  check "format execute output json"
    (Tui_screens.format_execute_output "[1,2]"
     = (Some "[\n  1,\n  2\n]", None)
     && Tui_screens.format_execute_output "{\"b\":1,\"a\":2}"
        = (Some "{\n  \"b\": 1,\n  \"a\": 2\n}", None)
     && Tui_screens.format_execute_output "{not json}" = (None, None))

(* --- path formatting --- *)

let () =
  check "abbreviate home"
    (Tui_util.abbreviate_home ~home:"/home/u" "/home/u/x/y" = "~/x/y"
     && Tui_util.abbreviate_home ~home:"/home/u" "/home/u" = "~"
     && Tui_util.abbreviate_home ~home:"/home/u" "/home/other"
        = "/home/other"
     && Tui_util.abbreviate_home ~home:"" "/home/u" = "/home/u");
  check "format path relative and home"
    (Tui_util.format_path ~base:"/a/b" (Some "c/d") = "c/d"
     && Tui_util.format_path ~base:"/a/b" (Some "/a/b") = "."
     && Tui_util.format_path ~home:"/home/u" ~base:"/a"
          (Some "/home/u/x")
        = "~/x"
     && Tui_util.format_path ~base:"/a" (Some "") = ""
     && Tui_util.format_path ~base:"/a" None = "")
