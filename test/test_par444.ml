(* par444: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx,
   activity-summary.ts, grouping/session.ts, rows.ts,
   dialog-execute.tsx, util/{tool-display,collapse-tool-output,
   locale,model,filetype,path-format,todo}.ts, ui/file-path.tsx;
   util/execute-output.ts; cli-rs routes/session/{messages,tools}
   and dialogs/execute.rs read as text only for cross-checks,
   never compiled or run).

   No new gap was provable this line; nothing was changed in
   lib/.  One stale expectation corrected: par412 made
   <foo@bar> literal text (email autolink domain needs a dot)
   but left par290's single-label-domain check red; it now
   asserts the par412 behavior.  Evidence:
   - ~134 fresh CommonMark/GFM markdown probes through
     text_part_lines (emphasis nesting/intraword underscore,
     code-span newline/trim rules, link/image/reference/
     footnote/autolink forms, strikethrough, headings/setext/
     thematic breaks, lists/tasks/loose lists/ordered
     interruption, blockquotes incl. lazy continuation,
     indented/fenced code, tables, hard/soft breaks, entities
     incl. NUL/surrogate/out-of-range, HTML block/inline,
     math delimiters, CRLF/tabs) all render as the established
     OpenTUI conceal behavior from par324-par440: reference
     definitions stay verbatim while shortcuts conceal,
     footnotes conceal to ^label, the inner of nested links
     wins, a task marker needs its space.
   - Tool rows (read/glob/grep/webfetch/websearch/write/edit/
     patch/subagent/execute/todo/question/skill/generic/shell)
     and transcript messages (user/shell/assistant footer/
     retry/free-limit/switch/notice/skill/compaction/revert/
     queued) rescanned against the TS sources above match,
     incl. activity-summary counts/busy labels, exploration
     plurals, reasoning-group Thought label, instructions
     distinct-file count, dialog-execute output split, and
     the filetype extension table (124/124 identical).
   - cli-rs differs from the TS TUI in places (subagent
     completion heading, Rust trim sets, empty previous-agent
     and empty variant handling); per docs/UPSTREAM-2.6.4.md
     ("TS TUI is the shipped surface ... align to TS") and
     par290's explicit decision, those are not adopted.
   - Known leftover, unchanged: TurnTokenUsage carries an
     extra cache Hit column / "(Z%)" summary suffix with no
     TS counterpart (par275); left in place under the user's
     existing-features-are-not-deleted rule, flagged for the
     parent to decide.

   The checks below lock a sample of the rescanned behavior. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par444: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let strip_ansi s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '\027' then (
        let rec stop j =
          if j >= n then n
          else if s.[j] >= '@' && s.[j] <= '~' then j + 1
          else stop (j + 1)
        in
        go (stop (i + 2)))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let md ?(width = 80) text =
  Tui_message.text_part_lines ~color:false ~width text
  |> List.map strip_ansi |> String.concat "\n"

let join lines = String.concat "\n" lines
let fffd = "\239\191\189"
let rule = String.concat "" (List.init 77 (fun _ -> "\226\148\128"))

(* --- markdown probe sample --- *)
let () =
  check "code span newline is space" (md "`a\nb`" = "   a b");
  check "code span trim one space" (md "`` ` ``" = "   `");
  check "link title concealed" (md "[a](b \"t\")" = "   a (b)");
  check "image alt only" (md "![alt](img)" = "   alt");
  check "setext heading" (md "Foo\n---" = "   Foo");
  check "thematic break after para"
    (md "Foo\n***" = "   Foo\n   " ^ rule);
  check "loose list blank"
    (md "- a\n- b\n\n- c" = "   - a\n   - b\n   \n   - c");
  check "quote heading"
    (md "> # head\n> text"
     = "   \226\148\130 head\n   \226\148\130 text");
  check "indented code"
    (md "    code\n\npara" = "   code\n   \n   para");
  check "indented para continuation"
    (md "para\n    not code" = "   para not code");
  check "table alignment"
    (contains (md "| a | b |\n| :- | -: |\n| 1 | 2 |") "b \226\148\130");
  check "task needs space"
    (md "- [ ] task\n- [X] done\n- [x]done"
     = "   - [ ] task\n   - [x] done\n   - xdone");
  check "hard break backslash" (md "a\\\nb" = "   a\n   b");
  check "hard break spaces" (md "a  \nb" = "   a\n   b");
  check "entities"
    (md "&copy; &amp; &#35; &#x23; &unknown; &copy"
     = "   \194\169 & # # &unknown; &copy");
  check "entity limits"
    (md "&#0; &#xD800; &#x110000; &#99999999;"
     = "   " ^ fffd ^ " " ^ fffd ^ " " ^ fffd ^ " &#99999999;");
  check "reference definition verbatim"
    (md "[foo]\n\n[foo]: /url" = "   foo\n   \n   [foo]: /url");
  check "footnote conceals"
    (md "a [^1]\n\n[^1]: note" = "   a ^1\n   \n   [^1]: note");
  check "nested link inner wins"
    (md "[a [b](c)](d)" = "   [a b (c)](d)");
  check "ordered 1 interrupts"
    (md "para\n1. list" = "   para\n   1. list");
  check "ordered 2 does not interrupt"
    (md "para\n2. not interrupt" = "   para 2. not interrupt");
  check "heading closing sequence"
    (md "# head # closed #" = "   head # closed");
  check "inline html literal"
    (md "a <b>bold</b> c" = "   a <b>bold</b> c");
  check "fence longer close" (md "```\ncode\n````" = "   code");
  check "math literal"
    (md "$x$" = "   $x$" && md "$$math$$" = "   $$math$$");
  check "crlf soft break" (md "line1\r\nline2" = "   line1 line2");
  check "nested quote"
    (md ">> nested" = "   \226\148\130 \226\148\130 nested");
  check "empty list item" (md "-\n- b" = "   - \n   - b");
  check "angle autolink"
    (md "<https://example.com/a_b>" = "   https://example.com/a_b");
  check "intraword underscore" (md "a_b_c" = "   a_b_c")

(* --- transcript: switch label variant handling (util/model.ts:
   an empty or "default" variant adds no parenthetical) --- *)
let () =
  let model variant : Tui_util.model_ref =
    { provider_id = "p"; model_id = "m"; variant }
  in
  let models = [ ("p", "m", "Model M") ] in
  check "switch label empty variant"
    (Tui_util.switch_label ~models (model (Some ""))
     = "Switched model to Model M");
  check "switch label default variant"
    (Tui_util.switch_label ~models (model (Some "default"))
     = "Switched model to Model M");
  check "switch label named variant"
    (Tui_util.switch_label ~models (model (Some "high"))
     = "Switched model to Model M (high)");
  check "switch label unknown model ref"
    (Tui_util.switch_label ~models
       { provider_id = "q"; model_id = "n"; variant = Some "high" }
     = "Switched model to q/n/high")

(* --- transcript: synthetic shell completion collapses the
   command whitespace (SessionNoticeMessageV2) --- *)
let () =
  let synthetic =
    Message.synthetic
      ~metadata:
        [
          ("source", Message.String "shell");
          ("state", Message.String "completed");
        ]
      ~description:"ls  -la\n  /tmp" "report"
  in
  let lines =
    Tui_message.message_lines ~color:false ~width:80 synthetic |> join
  in
  check "shell completion heading"
    (contains lines "\226\134\179 Shell finished \194\183 ls -la /tmp")

(* --- tool: dialog-execute output split (util/execute-output.ts) --- *)
let () =
  let json, rest =
    Tui_screens.format_execute_output
      "[\"x\"]\n\nWarnings:\n- boom\n\nLogs:\nhi"
  in
  check "execute output json indented" (json = Some "[\n  \"x\"\n]");
  check "execute output rest"
    (rest = Some "Warnings:\n- boom\n\nLogs:\nhi");
  let json, rest = Tui_screens.format_execute_output "{not json" in
  check "execute output non-json" (json = None && rest = None)

let () = print_endline "test_par444 ok"
