(* par285: markdown/tool-display/transcript rescan vs v2.6.6
   (packages/tui TS, read as text only). Gaps fixed:
   - JS .trim() gates/strips (TextPart, reasoningContent/Summary,
     UserMessage, stripAnsi(output.trim())) used String.trim's
     ASCII subset and the wrong strip/trim order, so NBSP/VT-only
     parts rendered and ANSI-wrapped tool output lost its inner
     leading spaces.
   - inline link destination validation: [a](/url foo) and
     [a](/url "t" extra) are not links; title-only [a]( "t")
     links empty; source mode keeps angle destination + title
     and code-span inner spaces verbatim.
   - GFM email autolink: sentence punctuation after the address
     no longer kills it, digit-leading local parts and
     mailto:/xmpp: link, an entity-like trailing "&hl;" and an
     unbalanced "}" are not part of a bare URL.
   - task list items in ordered lists and a checkbox ending the
     item; an ordered list not starting at 1 (or empty) does not
     interrupt a paragraph; fence info first word splits on tab.
   - user file chips deduplicateVisibleImages and the chip name
     falls back to source.uri only for source.type "uri".
   - webSearchProviderName Unicode uppercase; turn-token tool
     summary numbers use JS String(value). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par285: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let count_occurrences hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i acc =
    if i + ln > lh then acc
    else if String.sub hay i ln = needle then go (i + ln) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let join lines = String.concat "\n" lines
let md ?(width = 80) t = join (Tui_message.markdown_lines ~color:false ~width t)

let mds ?(width = 80) t =
  join
    (Tui_message.markdown_lines ~color:false ~mode:Tui_message.Source
       ~width t)

let mdc ?(width = 80) t = join (Tui_message.markdown_lines ~color:true ~width t)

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

let completed ?(metadata = None) ?(content = []) input =
  Message.Completed { input; content; metadata }

let str k v = (k, Message.String v)

let () =
  (* --- JS trim gates --- *)
  check "js_trim unicode set"
    (Tui_message.js_trim "\u{00a0}\011x\012\u{3000}\u{feff}" = "x");
  check "text part NBSP only hidden"
    (Tui_message.text_part_lines ~color:false ~width:80 "\u{00a0}\u{2003}"
     = []);
  check "text part VT only hidden"
    (Tui_message.text_part_lines ~color:false ~width:80 "\011\012" = []);
  check "reasoning content NBSP only empty"
    (Tui_message.reasoning_content "\u{00a0}[REDACTED]\u{2009}" = "");
  let title, body =
    Tui_message.reasoning_summary
      "\u{00a0}**\u{2003}Plan\u{2003}**\n\nbody\u{00a0}\011"
  in
  check "reasoning summary JS trim" (title = Some "Plan" && body = "body");
  check "user NBSP only hidden"
    (Tui_message.message_lines ~color:false ~width:80
       (Message.user "\u{00a0}")
     = []);

  (* --- stripAnsi(output.trim()) order: shell output --- *)
  let shell =
    join
      (Tui_message.tool_part_lines ~color:false ~width:80
         (tool "shell"
            (completed
               ~content:
                 [ Message.ToolText { text = "\027[31m  hi  \027[0m" } ]
               [ str "command" "x" ])))
  in
  check "shell output inner spaces kept" (contains shell "\u{2503}    hi");

  (* --- link destination validation / source verbatim --- *)
  check "link junk after destination not a link"
    (contains (md "[a](/url foo)") "(/url foo)"
    && not (contains (md "[a](/url foo)") "a (/url)"));
  check "link junk after title not a link"
    (not (contains (md "[a](/url \"t\" extra)") "a (/url)"));
  check "link title only empty destination"
    (contains (md "[a]( \"title\")") "a ()");
  check "link angle + title rendered"
    (contains (md "[a](<url> \"t\")") "a (url)");
  check "link source verbatim"
    (contains (mds "[a](<url> \"t\")") "[a](<url> \"t\")");
  check "image source verbatim"
    (contains (mds "![alt](/img.png \"t\")") "![alt](/img.png \"t\")");
  check "code span source verbatim" (contains (mds "` a `") "` a `");
  check "code span rendered stripped" (md "` a `" = "a");

  (* --- GFM autolinks --- *)
  let mail = mdc "mail foo@bar.baz." in
  check "email before sentence dot links"
    (contains mail "mfoo@bar.baz\027" && contains mail ".");
  check "digit email links"
    (contains (mdc "mail 9lives@bar.baz") "m9lives@bar.baz\027");
  check "mailto links"
    (contains (mdc "write mailto:foo@bar.baz now")
       "mmailto:foo@bar.baz\027");
  check "xmpp resource links"
    (contains (mdc "xmpp:foo@bar.baz/txt") "mxmpp:foo@bar.baz/txt\027");
  let www = mdc "www.google.com/search?q=commonmark&hl; end" in
  check "www entity-like tail excluded"
    (contains www "mwww.google.com/search?q=commonmark\027"
    && contains www "hl;");
  let brace = mdc "see www.example.com/a} end" in
  check "www unbalanced brace excluded"
    (contains brace "mwww.example.com/a\027");

  (* --- lists / fence info --- *)
  check "ordered task checkbox styled"
    (contains (mdc "1. [ ] task") "[ ] \027[");
  check "checkbox ending item" (md "- [x]" = "- [x] ");
  check "ordered list 2 does not interrupt paragraph"
    (md "para\n2. item\nmore" = "para 2. item more");
  check "ordered list 1 interrupts paragraph"
    (contains (md "para\n1. item") "para\n1. item");
  check "empty ordered item does not interrupt paragraph"
    (md "para\n1.\nmore" = "para 1. more");
  check "fence info tab split"
    (Tui_message.normalize_syntax_lang (Some "rust\tlinenums")
     = Some "rust");

  (* --- user file chips --- *)
  let image data =
    Message.Object
      [
        str "mime" "image/png";
        str "name" "pic.png";
        str "data" data;
        ("source", Message.Object [ str "type" "inline" ]);
        ("mention", Message.Object [ str "text" "[Image 1]" ]);
      ]
  in
  let user =
    Message.user
      ~files:[ image "AAAA"; image "AAAA"; image "BBBB" ]
      "look"
  in
  let text =
    join (Tui_message.message_lines ~color:false ~width:80 user)
  in
  check "duplicate inline image chips once"
    (count_occurrences text "pic.png" = 2);
  let inline_no_name =
    Message.user
      ~files:
        [
          Message.Object
            [
              str "mime" "image/png";
              ( "source",
                Message.Object
                  [ str "type" "inline"; str "uri" "data:image/png;base64,x" ]
              );
            ];
        ]
      "look"
  in
  check "inline source chip name is attachment"
    (contains
       (join
          (Tui_message.message_lines ~color:false ~width:80
             inline_no_name))
       "attachment");
  let uri_no_name =
    Message.user
      ~files:
        [
          Message.Object
            [
              str "mime" "text/plain";
              ( "source",
                Message.Object
                  [ str "type" "uri"; str "uri" "file:///tmp/a.txt" ] );
            ];
        ]
      "look"
  in
  check "uri source chip name is uri"
    (contains
       (join
          (Tui_message.message_lines ~color:false ~width:80 uri_no_name))
       "file:///tmp/a.txt");

  (* --- provider name / JS number text --- *)
  check "provider unicode uppercase"
    (Tui_message.web_search_provider_name (Some "\u{00fc}ber")
     = "\u{00dc}ber");
  check "provider sharp s uppercase"
    (Tui_message.web_search_provider_name (Some "\u{00df}eta") = "SSeta");
  let summary =
    Tui_message.turn_token_tool_summary
      (tool "plugin_tool"
         (completed
            [
              ("count", Message.Float 1e21);
              ("ratio", Message.Float 1e-7);
            ]))
  in
  check "turn token JS numbers" (summary = "count: 1e+21  ratio: 1e-7");
  print_endline "par285 ok"
