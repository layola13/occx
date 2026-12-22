(* par356: transcript/markdown/tool rescan vs opencode v2.6.6
   (native <markdown> conceal, CommonMark/GFM rules as in
   par324/par328/par332/par336/par340/par344/par348/par352;
   original read as text only).

   Gaps fixed:
   - A literal NUL in markdown text is U+FFFD (CommonMark
     insecure characters), in prose, code fences/spans and
     headings alike, instead of a raw NUL byte reaching the
     rendered line -- the same replacement &#0; already got.
   - A footnote reference inside a link label or image alt
     conceals like anywhere else ("[x[^1]](/u)" shows
     "x^1 (/u)", "![x[^1]](/i)" shows "x^1"); it is its own
     inline element, not a nested link.  A bare [bracket] in
     a label/alt stays literal (par332), and a footnote label
     followed by ( [ or : is a link/definition, not a
     reference.
   - Generic tool details output is Rust-trimmed before the
     ANSI strip (cli-rs tools/generic.rs shown_output:
     output.trim() then strip_ansi_sequences), so U+0085
     edges trim and U+FEFF edges stay, instead of the JS
     trim set (the reverse on both). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par356: " ^ name)

let md text = Tui_message.markdown_lines ~color:false ~width:80 text
let join = String.concat "\n"
let fffd = "\239\191\189"

(* --- literal NUL is U+FFFD --- *)
let () =
  check "nul prose" (md "a\000b" = [ "a" ^ fffd ^ "b" ]);
  check "nul fence" (md "```\na\000b\n```" = [ "a" ^ fffd ^ "b" ]);
  check "nul code span" (md "`a\000b` x" = [ "a" ^ fffd ^ "b x" ]);
  check "nul heading" (md "# a\000b" = [ "a" ^ fffd ^ "b" ]);
  check "nul list" (md "- a\000b" = [ "- a" ^ fffd ^ "b" ]);
  check "nul quote" (md "> a\000b" = [ "│ a" ^ fffd ^ "b" ]);
  check "nul entity unchanged" (md "&#0;" = [ fffd ]);
  check "no nul unchanged" (md "plain text" = [ "plain text" ])

(* --- footnote reference in link label / image alt --- *)
let () =
  check "footnote in link label"
    (join (md "[x[^1]](/u)\n\n[^1]: note")
     = "x^1 (/u)\n\n[^1]: note");
  check "footnote in image alt"
    (join (md "![x[^1]](/i)\n\n[^1]: note") = "x^1\n\n[^1]: note");
  check "footnote label only"
    (md "[^1] and [x [^a] y](/u)" = [ "^1 and x ^a y (/u)" ]);
  check "bare bracket in label stays literal"
    (md "[x [foo] y](/u)" = [ "x [foo] y (/u)" ]);
  check "bare bracket in alt stays literal"
    (md "![a [b] c](/img)" = [ "a [b] c" ]);
  check "footnote-shaped link in label is inner link"
    (md "[x [^1](/inner)](/outer)" = [ "[x ^1 (/inner)](/outer)" ]);
  check "footnote in emph label"
    (md "[*x[^1]*](/u)" = [ "x^1 (/u)" ])

(* --- generic details output: Rust trim --- *)
let str k v = (k, Message.String v)

let tool name state =
  Message.Tool
    {
      id = "tool-1";
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let generic output =
  tool "custom_tool"
    (Message.Completed
       {
         input = [ str "arg" "value" ];
         content = [ Message.ToolText { text = output } ];
         metadata = None;
       })

let details output =
  join
    (Tui_message.tool_part_lines ~color:false ~width:80
       ~expanded_keys:[ "details tool-1" ] (generic output))

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let () =
  let nel = "\194\133" (* U+0085 *) in
  let bom = "\239\187\191" (* U+FEFF *) in
  check "details output plain"
    (contains (details "hello") "output: hello");
  check "details output NEL trims"
    (contains (details (nel ^ "hello" ^ nel)) "output: hello");
  check "details output BOM stays"
    (contains (details (bom ^ "hello" ^ bom))
       ("output: " ^ bom ^ "hello" ^ bom));
  check "details output spaces trim"
    (contains (details "  hello  ") "output: hello");
  check "details output ansi stripped after trim"
    (contains (details "  \027[31mhello\027[0m  ") "output: hello");
  print_endline "test_par356 ok"
