(* par324: transcript/tool/markdown rescan vs opencode v2.6.6 TS TUI
   (routes/session/message-parts.tsx native <markdown> conceal, i.e.
   CommonMark/GFM block+inline rules as in par320; read as text only).

   Gaps fixed:
   - HTML block type 6 boundary: an opening tag may be followed by
     whitespace, '>' or "/>" only, a closing tag by whitespace, '>'
     or end of line only.  <div/foo> and </div/> are paragraph text
     (inline raw HTML), not blocks swallowing the rest of the
     message up to a blank line; <div/> and </div > still open one.
   - HTML block type 1 end condition: the first line containing an
     end tag </pre>, </script>, </style> or </textarea> (it need not
     match the opener).  </prex> / </pre > do not end the block, and
     </script> ends a <pre> block (including on the opener line).
   - Hard breaks: a trailing run of backslashes is a hard break
     only when odd (the last one is unescaped), keeping the escaped
     pairs as literal backslashes; a backslash before the two-space
     hard break stays literal instead of being stripped.
   - GFM table cell splitting: pipes inside a code span whose
     closing run has the opening run's length do not split (a
     double-backtick span holding a pipe is one cell), an unmatched
     backtick does not protect later pipes, and "\\|" is an escaped
     backslash followed by a cell separator, not an escaped pipe. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par324: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let md text =
  String.concat "\n"
    (Tui_message.markdown_lines ~color:false ~width:80 text)

(* --- HTML block type 6 boundary --- *)
let () =
  let out = md "<div/foo>\n**bold**\n\nnext" in
  check "div/foo is not an html block" (not (contains out "**bold**"));
  check "div/foo paragraph reflows" (contains out "<div/foo> bold");
  let out = md "</div/>\n**bold**\n\nnext" in
  check "closing div slash is not an html block"
    (not (contains out "**bold**"));
  let out = md "<div/>\n**bold**\n\nnext" in
  check "div self-closing opens html block" (contains out "**bold**");
  let out = md "</div >\n**bold**\n\nnext" in
  check "closing div space opens html block" (contains out "**bold**");
  let out = md "<div>\n**bold**\n\nnext" in
  check "div still opens html block" (contains out "**bold**")

(* --- HTML block type 1 end condition --- *)
let () =
  let out = md "<pre>\n**x**\n</prex>\n**y**\n</pre>\n**z**" in
  check "prex does not end type1 block" (contains out "**y**");
  check "pre end tag ends type1 block" (not (contains out "**z**"));
  let out = md "<pre>\n**x**\n</script>\n**y**" in
  check "script end tag ends pre block" (not (contains out "**y**"));
  let out = md "<pre></script>\n**y**" in
  check "end tag on opener line ends type1 block"
    (not (contains out "**y**"));
  let out = md "<script>\n**x**\n</script >\n**y**\n</script>\n**z**" in
  check "script space end tag does not end block" (contains out "**y**");
  check "script end tag ends block" (not (contains out "**z**"))

(* --- hard break backslash parity --- *)
let () =
  (* three backslashes: one escaped pair + hard break *)
  check "triple backslash hard break" (md "foo\\\\\\\nbar" = "foo\\\nbar");
  (* two backslashes: escaped, soft wrap reflows *)
  check "double backslash no hard break" (md "foo\\\\\nbar" = "foo\\ bar");
  (* one backslash: hard break, concealed *)
  check "single backslash hard break" (md "foo\\\nbar" = "foo\nbar");
  (* backslash before a two-space hard break stays literal *)
  check "backslash before two-space break" (md "foo\\  \nbar" = "foo\\\nbar");
  (* trailing triple backslash at end of text: an escaped pair
     plus a literal lone backslash (par348) *)
  check "trailing triple backslash" (md "foo\\\\\\" = "foo\\\\")

(* --- GFM table cell splitting --- *)
let () =
  let out =
    md "| a | b |\n| --- | --- |\n| ``x | y`` | z |"
  in
  check "double-backtick pipe stays in cell" (contains out "x | y");
  check "double-backtick row keeps second cell" (contains out "z");
  let out = md "| a | b |\n| --- | --- |\n| `x | y | z |" in
  check "unmatched backtick pipe splits" (contains out "`x");
  check "unmatched backtick second cell" (contains out "y");
  check "unmatched backtick extra cell dropped" (not (contains out "z"));
  let out = md "| a | b |\n| --- | --- |\n| x\\\\| y |" in
  check "escaped backslash then separator first cell" (contains out "x\\");
  check "escaped backslash then separator second cell" (contains out "y");
  let out = md "| a | b |\n| --- | --- |\n| x\\|y | z |" in
  check "escaped pipe stays in cell" (contains out "x|y");
  check "escaped pipe row keeps second cell" (contains out "z")

let () = print_endline "par324 ok"
