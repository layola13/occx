(* par500: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI ui/link.tsx urlRanges + find-view.tsx FindText user
   prompt links; original read as text only, never compiled or
   run).

   Gap fixed: click resolution for a painted user-prompt URL
   (Tui_notty.url_ranges / link_at_lines, the notty stand-in for
   opentui's per-cell link marks) scanned bytes and stopped a
   URL only at ASCII space/tab/CR/LF.  urlRanges excludes the
   full JS whitespace set, so a URL followed by an NBSP and a
   word resolved to an href swallowing both, while the painted
   link itself stops at the NBSP (tui_message
   user_text_rendered already decodes JS whitespace).  The scan
   now decodes code points and stops at Tui_util.is_js_whitespace
   (VT/FF, NBSP, OGHAM, U+2000-200A, LS/PS, NNBSP, MMSP,
   ideographic space, BOM).

   Rescanned without a further provable gap: markdown block /
   inline edges (entities, hard breaks, crossing emphasis,
   reference labels, fences, tables, autolinks), locale /
   collapse-tool-output, activity summary, find pattern/ranges,
   reasoning summary, diff rows/split pairing, and tool rows
   (read offset/limit shapes, glob/grep counts, question/todo/
   skill, patch targets/applied/files, shell stopped/background,
   execute calls/files, diagnostics, denied-error spinner).
   A few of those edges are pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par500: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let ranges text = Tui_notty.url_ranges text
let hrefs text = List.map (fun (_, _, href) -> href) (ranges text)

let () =
  (* the gap: every JS whitespace ends the URL *)
  check "nbsp ends url"
    (hrefs "see https://example.com/a\xc2\xa0end"
     = [ "https://example.com/a" ]);
  check "vt ends url"
    (hrefs "see https://example.com/a\x0bend"
     = [ "https://example.com/a" ]);
  check "ff ends url"
    (hrefs "see https://example.com/a\x0cend"
     = [ "https://example.com/a" ]);
  check "ogham ends url"
    (hrefs "see https://example.com/a\xe1\x9a\x80end"
     = [ "https://example.com/a" ]);
  check "en quad ends url"
    (hrefs "see https://example.com/a\xe2\x80\x80end"
     = [ "https://example.com/a" ]);
  check "ls ends url"
    (hrefs "see https://example.com/a\xe2\x80\xa8end"
     = [ "https://example.com/a" ]);
  check "ps ends url"
    (hrefs "see https://example.com/a\xe2\x80\xa9end"
     = [ "https://example.com/a" ]);
  check "nnbsp ends url"
    (hrefs "see https://example.com/a\xe2\x80\xafend"
     = [ "https://example.com/a" ]);
  check "mmsp ends url"
    (hrefs "see https://example.com/a\xe2\x81\x9fend"
     = [ "https://example.com/a" ]);
  check "ideographic ends url"
    (hrefs "see https://example.com/a\xe3\x80\x80end"
     = [ "https://example.com/a" ]);
  check "bom ends url"
    (hrefs "see https://example.com/a\xef\xbb\xbfend"
     = [ "https://example.com/a" ]);
  check "nbsp inside host ends url there"
    (hrefs "see https://exa\xc2\xa0mple.com end" = [ "https://exa" ]);
  check "range stops before nbsp word"
    (ranges "https://example.com/a\xc2\xa0end"
     = [ (0, 21, "https://example.com/a") ]);
  check "second url after nbsp found"
    (hrefs "https://a.com\xc2\xa0https://b.com"
     = [ "https://a.com"; "https://b.com" ]);
  check "click past nbsp is not the link"
    (Tui_notty.link_at_lines
       [ "https://example.com/a\xc2\xa0end" ]
       ~x:22 ~y:0
     = None);
  check "click on url still resolves"
    (Tui_notty.link_at_lines
       [ "https://example.com/a\xc2\xa0end" ]
       ~x:5 ~y:0
     = Some "https://example.com/a");

  (* urlRanges pins: delimiters, trailing punctuation, scheme *)
  check "plain url" (hrefs "see https://example.com/a end"
                     = [ "https://example.com/a" ]);
  check "trailing punct stripped"
    (hrefs "see (https://example.com/a). end"
     = [ "https://example.com/a" ]);
  check "trailing backslash stays"
    (hrefs "see https://example.com/a\\ end"
     = [ "https://example.com/a\\" ]);
  check "uppercase scheme is not a link"
    (hrefs "see HTTPS://example.com/a end" = []);
  check "quote stops url"
    (hrefs "see \"https://example.com/a\" end"
     = [ "https://example.com/a" ]);
  check "backtick stops url"
    (hrefs "see `https://example.com/a` end"
     = [ "https://example.com/a" ]);
  check "angle stops url"
    (hrefs "see <https://example.com/a> end"
     = [ "https://example.com/a" ]);
  check "hostless dropped, scan resumes after it"
    (hrefs "https://. https://b.com" = [ "https://b.com" ]);
  check "no links" (hrefs "no links here" = []);

  (* transcript pins from the rescan *)
  let md text =
    String.concat "\n"
      (Tui_message.markdown_lines ~color:false ~width:80 text)
  in
  check "entity numeric edges"
    (md "&#35; &#x22; &#0; &#999999999;"
     = "# \" \xef\xbf\xbd &#999999999;");
  check "hard break" (md "foo  \nbar" = "foo\nbar");
  check "full ref blank label is literal"
    (md "[foo][ ]\n\n[foo]: /url" = "foo[ ]\n\n[foo]: /url");
  check "table blank row kept"
    (contains (md "| a |\n|---|\n|  |\n| b |") "b");

  let tool ?(state = `Completed) ?(metadata = []) id name input =
    let state =
      match state with
      | `Completed ->
          Message.Completed { input; content = []; metadata = Some metadata }
      | `Error msg ->
          Message.Error
            {
              input;
              error =
                {
                  Message.type_ = "unknown";
                  message = msg;
                  status = None;
                  retryAfterMs = None;
                  response_body = None;
                };
              content = Some [];
              metadata = Some metadata;
            }
    in
    Message.Tool
      {
        id;
        name;
        executed = None;
        native = None;
        state;
        time_created = 0L;
        time_ran = None;
        time_completed = Some 2000L;
      }
  in
  let render content =
    String.concat "\n"
      (Tui_message.message_lines ~color:false ~width:80 ~frame:1
         ~verbosity:Tui_message.High
         (Message.assistant ~id:"msg1" ~agent:"build"
            ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
            content))
  in
  let s v = Message.String v in
  (* Read: string offset/limit read through finiteNumber||fallbacks *)
  check "read string offset limit"
    (contains
       (render
          [ tool "t1" "read"
              [ ("path", s "a.txt"); ("offset", s "5"); ("limit", s "10") ] ])
       "Read a.txt:1-0");
  check "read float offset limit"
    (contains
       (render
          [ tool "t1" "read"
              [ ("path", s "a.txt");
                ("offset", Message.Float 2.5);
                ("limit", Message.Float 3.5) ] ])
       "Read a.txt:2.5-5");
  (* Question: an empty answers array is truthy, so the block shows *)
  check "question empty answers block"
    (contains
       (render
          [ tool
              ~metadata:[ ("answers", Message.Array []) ]
              "t1" "question"
              [ ( "questions",
                  Message.Array
                    [ Message.Object [ ("question", s "Q?") ] ] ) ] ])
       "# Questions");
  (* InlineTool: a denied generic tool is neither complete nor
     failed, so it keeps the pending spinner row *)
  check "denied generic keeps pending"
    (contains
       (render
          [ tool ~state:(`Error "user rejected permission to run") "t1"
              "mcp_tool" [] ])
       "mcp_tool");
  check "glob zero count hidden"
    (not
       (contains
          (render
             [ tool ~metadata:[ ("count", Message.Int 0) ] "t1" "glob"
                 [ ("pattern", s "*.ml") ] ])
          "match"));
  print_endline "test_par500 ok"
