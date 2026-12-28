(* par290: markdown/tool-display/transcript rescan vs v2.6.6
   (packages/tui TS, read as text only). Gaps fixed:
   - markdown named entities decode through the full HTML5 table
     (&AElig; &eacute; &Omega; &Tab; &colon; &rArr;), not a
     hand-picked subset; unknown names stay literal.
   - HTML blocks (CommonMark types 1-6): <?..?>, <![CDATA[..]]> and
     <!DOCTYPE ..> open blocks, a block closing on its first line
     still separates the next line, a closing tag needs a boundary
     (</divx> is paragraph text), and a block interrupts a
     paragraph instead of folding into it with emphasis parsed.
   - <...> email autolinks validate the address (<@foo>, <a@@b>,
     <a@> are raw HTML/text, not links).
   - table rows stop at a list item / blockquote / HTML block.
   - Glob/Grep counts: Show when={finiteNumber(...)} hides 0.
   - genericToolSummary/executeCallSummary collapse only the args;
     the tool name is verbatim.
   - fitExecuteCallSummary: URL.parse-invalid hosts (empty
     hostname before a port, forbidden host code points, [foo])
     are not shortened.
   - webSearchProviderName Unicode uppercase beyond Latin-1
     (Latin Extended, ſ, µ, ı, fullwidth, ligatures).
   - synthetic subagent completion heading is the TS
     SessionNoticeMessageV2 form for every source
     ("↳ Explore finished · ..." / "! Explore failed · ..."),
     not the cli-rs report line.
   - compaction summary/fold gate uses JS trim; a whitespace-only
     reasoning title is no title.
   - Locale.number / tok/s use JS toFixed(1) tie rounding
     (1250 -> "1.3K", not printf's "1.2K"). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par290: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let join lines = String.concat "\n" lines
let md t = join (Tui_message.markdown_lines ~color:false ~width:80 t)
let mdc t = join (Tui_message.markdown_lines ~color:true ~width:80 t)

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

let completed ?(metadata = None) input =
  Message.Completed { input; content = []; metadata }

let str k v = (k, Message.String v)

let tool_lines name state =
  join (Tui_message.tool_part_lines ~color:false ~width:80 (tool name state))

let () =
  (* --- entities --- *)
  check "entities full table"
    (md "&AElig; &eacute; &Omega; &szlig; &colon; &rArr;"
     = "\u{c6} \u{e9} \u{3a9} \u{df} : \u{21d2}");
  check "entity tab" (md "a&Tab;b" = "a\tb");
  check "entity unknown literal" (md "&unknownzz;" = "&unknownzz;");
  check "entity semicolon required" (md "&eacute x" = "&eacute x");

  (* --- HTML blocks --- *)
  let interrupt = md "para\n<div>\n*x*\n</div>\n\nafter" in
  check "html block interrupts paragraph"
    (contains interrupt "para\n<div>\n*x*\n</div>"
    && not (contains interrupt "para <div>"));
  check "html comment separates next line"
    (md "<!-- c -->\n*x*" = "<!-- c -->\nx");
  check "html pi block" (md "<?php echo 1; ?>\n*x*" = "<?php echo 1; ?>\nx");
  check "html cdata block"
    (md "<![CDATA[\n*x*\n]]>\n\nafter" = "<![CDATA[\n*x*\n]]>\n\nafter");
  check "html doctype block"
    (md "<!DOCTYPE html>\n*x*" = "<!DOCTYPE html>\nx");
  (* par328: </divx> is not a type 6 block (no boundary after
     div), but a lone complete closing tag is a type 7 block, so
     it runs verbatim to the blank line *)
  check "closing custom tag is type7 block"
    (md "</divx>\n*x*" = "</divx>\n*x*");
  check "pre same line block" (md "<pre>*x*</pre>\n*y*" = "<pre>*x*</pre>\ny");

  (* --- autolink email validation --- *)
  let links = mdc "<@foo> <a@@b> <a@> <foo@bar.baz>" in
  check "bad emails not links"
    (not (contains links "m@foo\027")
    && not (contains links "ma@@b\027")
    && not (contains links "ma@\027")
    && contains links "mfoo@bar.baz\027");
  (* par412: the domain needs a dot, so a single-label domain
     is literal text, not a mailto link; this expectation was
     left red by that change and is corrected here (par444) *)
  check "email single label domain not link"
    (not (contains (mdc "<foo@bar>") "mfoo@bar\027")
    && contains (md "<foo@bar>") "<foo@bar>");
  check "email hyphen label edge not link"
    (not (contains (mdc "<foo@-bar.baz>") "mfoo@-bar.baz\027"));

  (* --- table rows stop at other blocks --- *)
  let table = md "| a | b |\n|---|---|\n| 1 | 2 |\n- item" in
  check "table stops at list item"
    (contains table "- item" && not (contains table "\u{2502} - item"));

  (* --- glob/grep count 0 --- *)
  check "glob count 0 hidden"
    (not
       (contains
          (tool_lines "glob"
             (completed
                ~metadata:(Some [ ("count", Message.Int 0) ])
                [ str "pattern" "*.ml" ]))
          "(0 matches)"));
  check "glob count 1 shown"
    (contains
       (tool_lines "glob"
          (completed
             ~metadata:(Some [ ("count", Message.Int 1) ])
             [ str "pattern" "*.ml" ]))
       "(1 match)");
  check "grep matches 0 hidden"
    (not
       (contains
          (tool_lines "grep"
             (completed
                ~metadata:(Some [ ("matches", Message.Float 0.) ])
                [ str "pattern" "x" ]))
          "(0 matches)"));
  check "grep matches negative shown"
    (contains
       (tool_lines "grep"
          (completed
             ~metadata:(Some [ ("matches", Message.Int (-1)) ])
             [ str "pattern" "x" ]))
       "(-1 matches)");

  (* --- summary tool name verbatim --- *)
  check "generic summary tool verbatim"
    (contains
       (tool_lines "my  tool\tname" (completed [ str "arg" "a  b" ]))
       "my  tool\tname [arg=a b]");
  check "generic summary no args verbatim"
    (contains (tool_lines "my  tool" (completed [])) "my  tool");
  check "execute summary tool verbatim"
    (Tui_message.execute_call_summary "my  tool" [ ("k", "a  b") ]
     = "my  tool [k=a b]");

  (* --- fit execute URL host validation --- *)
  let fit url =
    Tui_message.fit_execute_call_summary "fetch" [ ("url", url) ] 30
  in
  check "fit empty hostname not shortened"
    (fit "https://:8080/alpha/beta/gamma"
     = "fetch [url=https://:8080/alpha/beta/gamma]");
  check "fit bracket non-ipv6 not shortened"
    (fit "https://[foo]/alpha/beta/gamma"
     = "fetch [url=https://[foo]/alpha/beta/gamma]");
  check "fit forbidden host char not shortened"
    (fit "https://exa^mple.com/alpha/beta/gamma"
     = "fetch [url=https://exa^mple.com/alpha/beta/gamma]");
  check "fit valid ipv6 shortened"
    (fit "https://[::1]/alpha/beta/gamma"
     <> "fetch [url=https://[::1]/alpha/beta/gamma]");

  (* --- provider uppercase --- *)
  check "provider latin extended"
    (Tui_message.web_search_provider_name (Some "\u{101}bc")
     = "\u{100}bc");
  check "provider long s"
    (Tui_message.web_search_provider_name (Some "\u{17f}earch")
     = "Search");
  check "provider micro"
    (Tui_message.web_search_provider_name (Some "\u{b5}icro")
     = "\u{39c}icro");
  check "provider dotless i"
    (Tui_message.web_search_provider_name (Some "\u{131}stanbul")
     = "Istanbul");
  check "provider fullwidth"
    (Tui_message.web_search_provider_name (Some "\u{ff41}bc")
     = "\u{ff21}bc");
  check "provider ligature"
    (Tui_message.web_search_provider_name (Some "\u{fb00}oo") = "FFoo");

  (* --- synthetic completion heading --- *)
  let synthetic ?state source =
    Message.synthetic
      ~metadata:
        ([
           ("source", Message.String source);
           ("agent", Message.String "explore");
         ]
        @
        match state with
        | Some state -> [ ("state", Message.String state) ]
        | None -> [])
      ~description:"find the bug" "report"
  in
  let synth ?state source =
    join
      (Tui_message.message_lines ~color:false ~width:80
         (synthetic ?state source))
  in
  check "synthetic subagent completed"
    (contains (synth ~state:"completed" "subagent")
       "\u{21b3} Explore finished \u{b7} find the bug");
  check "synthetic subagent error"
    (contains (synth ~state:"error" "subagent")
       "! Explore failed \u{b7} find the bug");
  check "synthetic subagent cancelled"
    (contains (synth ~state:"cancelled" "subagent")
       "! Explore cancelled \u{b7} find the bug");
  check "synthetic subagent no state"
    (contains (synth "subagent") "! Explore finished \u{b7} find the bug");

  (* --- compaction JS trim / reasoning empty title --- *)
  let compaction summary =
    Message.Compaction
      {
        base = Message.base ();
        reason = "manual";
        status =
          Message.Compaction_completed
            {
              model = None;
              credentialID = None;
              native_messages = None;
              native_extra = [];
              summary;
              cost = None;
              tokens = None;
            };
      }
  in
  check "compaction NBSP summary empty"
    (join
       (Tui_message.message_lines ~color:false ~width:80
          (compaction "\u{a0}\u{2003}"))
     |> fun text -> not (contains text "\u{a0}"));
  let title, body = Tui_message.reasoning_summary "** **\n\nbody" in
  check "reasoning whitespace title none" (title = None && body = "body");

  (* --- JS toFixed(1) ties --- *)
  check "locale number tie up" (Tui_util.locale_number 1250. = "1.3K");
  check "locale number tie already up"
    (Tui_util.locale_number 1750. = "1.8K");
  check "locale number non-tie" (Tui_util.locale_number 1200. = "1.2K");
  check "js to fixed tie" (Tui_util.js_to_fixed_1 1.25 = "1.3");
  check "js to fixed tie odd" (Tui_util.js_to_fixed_1 1.75 = "1.8");
  check "js to fixed negative tie" (Tui_util.js_to_fixed_1 (-1.25) = "-1.3")
