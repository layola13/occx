(* par328: transcript/tool/markdown rescan vs opencode v2.6.6 TS TUI
   (routes/session/{index,message-parts}.tsx native <markdown>
   conceal, i.e. CommonMark/GFM block+inline rules as in par324;
   read as text only).

   Gaps fixed:
   - ApplyPatch applied blocks: the header path is formatted
     (pathFormatter.format) but the body FilePath shows the
     resource verbatim, truncated to width - 5.
   - PatchedFiles / applied blocks pass the part to BlockTool, so
     a failed patch repeats its error row in every file block
     (execute script changes pass no part and stay error-free).
   - HTML block type 7: a line holding only a complete custom
     open/closing tag (attributes included, script/pre/style/
     textarea excluded) runs verbatim to the next blank line, but
     cannot interrupt a paragraph.
   - Link labels: brackets inside a code span are literal, so
     [a `]` b](/url) labels "a `]` b" (inline, image and
     reference forms); an unmatched backtick protects nothing.
   - List interruption: an empty bullet item cannot interrupt a
     paragraph (a lone "-" stays a setext underline), and a
     blockquote lazy continuation follows the same rule (an
     ordered item not starting at 1 continues the quoted
     paragraph instead of ending the quote).
   - SessionSwitchMessageV2 rows word-wrap in their paddingLeft 3
     column (agent/model switch and the location directory). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par328: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let count haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i acc =
    if i + n > h then acc
    else go (i + 1) (if String.sub haystack i n = needle then acc + 1 else acc)
  in
  go 0 0

let join = String.concat "\n"
let str k v = (k, Message.String v)

let md text =
  join (Tui_message.markdown_lines ~color:false ~width:80 text)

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

let err message : Message.error =
  {
    type_ = "unknown";
    message;
    status = None;
    retryAfterMs = None;
    response_body = None;
  }

(* --- ApplyPatch applied: verbatim resource body --- *)
let () =
  let lines =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~directory:"/tmp/proj"
      (tool "apply_patch"
         (Message.Completed
            {
              input = [ str "patchText" "*** Update File: src/x.txt" ];
              content = [];
              metadata =
                Some
                  [
                    ( "applied",
                      Message.Array
                        [
                          Message.Object
                            [
                              str "type" "update";
                              str "resource" "/tmp/proj/src/x.txt";
                            ];
                        ] );
                  ];
            }))
    |> join
  in
  check "applied header path formatted"
    (contains lines "Patched src/x.txt");
  check "applied body resource verbatim"
    (contains lines "/tmp/proj/src/x.txt")

(* --- failed patch: error repeats per file/applied block --- *)
let () =
  let file path =
    Message.Object
      [
        str "type" "update";
        str "relativePath" path;
        str "filePath" path;
        str "patch" "@@ -1 +1 @@\n-a\n+b";
        ("additions", Message.Int 1);
        ("deletions", Message.Int 1);
      ]
  in
  let lines =
    Tui_message.tool_part_lines ~color:false ~width:80
      (tool "apply_patch"
         (Message.Error
            {
              input = [ str "patchText" "*** Update File: a.txt" ];
              error = err "patch blew up";
              content = None;
              metadata =
                Some
                  [
                    ( "files",
                      Message.Array [ file "a.txt"; file "b.txt" ] );
                  ];
            }))
    |> join
  in
  check "patch error in each file block"
    (count lines "patch blew up" = 2);
  let lines =
    Tui_message.tool_part_lines ~color:false ~width:80
      (tool "apply_patch"
         (Message.Error
            {
              input = [ str "patchText" "*** Update File: a.txt" ];
              error = err "patch blew up";
              content = None;
              metadata =
                Some
                  [
                    ( "applied",
                      Message.Array
                        [
                          Message.Object
                            [ str "type" "add"; str "resource" "a.txt" ];
                          Message.Object
                            [ str "type" "delete"; str "resource" "b.txt" ];
                        ] );
                  ];
            }))
    |> join
  in
  check "patch error in each applied block"
    (count lines "patch blew up" = 2)

(* --- HTML block type 7 --- *)
let () =
  let out = md "<foo>\n**bold**\n\nnext" in
  check "custom tag opens html block" (contains out "**bold**");
  let out = md "<foo bar=\"x>y\" baz=qux />\n**bold**\n\nnext" in
  check "custom tag with attrs opens html block"
    (contains out "**bold**");
  let out = md "</foo>\n**bold**\n\nnext" in
  check "custom closing tag opens html block"
    (contains out "**bold**");
  let out = md "<foo> bar\n**bold**" in
  check "tag with trailing text is paragraph"
    (not (contains out "**bold**"));
  let out = md "para\n<foo>\n**bold**" in
  check "type7 cannot interrupt paragraph"
    (contains out "para <foo> bold");
  let out = md "<pre/>\n**bold**" in
  check "pre is not type7" (not (contains out "**bold**"));
  let out = md "<foo =bar>\n**bold**" in
  check "invalid attr is paragraph" (not (contains out "**bold**"));
  let out = md "<foo-bar>\n**bold**\n\nnext" in
  check "hyphenated custom tag opens html block"
    (contains out "**bold**")

(* --- link label code spans --- *)
let () =
  check "code span bracket in link label"
    (contains (md "[a `]` b](/url)") "a ] b (/url)");
  check "code span bracket in image label"
    (contains (md "![a `]` b](/img)") "a ] b");
  check "code span bracket in reference label"
    (contains (md "[a `]` b][ref]") "a ] b"
    && not (contains (md "[a `]` b][ref]") "[ref]"));
  check "unmatched backtick protects no bracket"
    (contains (md "[a `] b](/url)") "a `")

(* --- list interruption / quote lazy continuation --- *)
let () =
  check "empty bullet does not interrupt paragraph"
    (md "foo\n*\nbar" = "foo * bar");
  check "empty plus does not interrupt paragraph"
    (md "foo\n+\nbar" = "foo + bar");
  check "lone dash stays setext" (md "foo\n-" = "foo");
  check "quote lazy ordered continuation"
    (contains (md "> foo\n2. bar") "foo 2. bar");
  check "quote lazy empty bullet continuation"
    (contains (md "> foo\n*") "foo *")

(* --- switch/location wrap --- *)
let () =
  let lines =
    Tui_message.message_lines_flat ~color:false ~width:24
      (Message.AgentSelected
         {
           base = Message.base ();
           agent = "very-long-agent-name";
           previous = Some "another-long-agent";
         })
  in
  check "agent switch wraps" (List.length lines > 1);
  check "agent switch continuation indented"
    (List.for_all
       (fun l -> String.length l >= 3 && String.sub l 0 3 = "   ")
       lines);
  let lines =
    Tui_message.message_lines_flat ~color:false ~width:24
      (Message.LocationSwitched
         {
           base = Message.base ();
           location =
             {
               directory = "/some/very/long/directory/path";
               workspaceID = None;
             };
           projectID = None;
           subpath = None;
           previous = None;
         })
  in
  check "location switch wraps" (List.length lines > 1);
  check "location switch keeps directory"
    (contains (join lines) "directory/path"
    || contains (join lines) "directory")

let () = print_endline "par328 ok"
