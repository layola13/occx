(* par368: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx and
   util/{tool-display,collapse-tool-output}.ts, cross-checked
   against cli-rs routes/session/tools; read as text only).
   Markdown follows the CommonMark/GFM engine OpenTUI ships.

   Gaps fixed:
   - Emphasis flanking treated every non-ASCII byte as
     alphanumeric, so _a_ beside a CJK full stop, a guillemet or
     an em dash never emphasized and a NBSP did not count as
     the whitespace it is.  Flanking now decodes the
     neighbouring codepoint and classifies it by the CommonMark
     Unicode whitespace/punctuation notions.
   - A URI autolink accepted '<' inside it (<ab:<cd> concealed
     its brackets); the scheme form excludes whitespace, control
     and angle brackets.
   - Bare GFM autolinks linkified any http://host and any
     www. domain with a dot, underscores in the last two domain
     segments included.  www./scheme:// now require a valid
     domain (at least one period, no underscores in the last
     two segments); a port/path after the domain still rides.
   - The generic tool toggle span covered the whole entry, so
     clicking the expanded details box collapsed it; only the
     InlineTool row (plus its expanded error) is clickable in
     GenericTool, the details box is not. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par368: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let md ?(color = false) text =
  String.concat "\n"
    (Tui_message.markdown_lines ~color ~width:80 text)

(* --- Unicode flanking --- *)
let () =
  check "cjk stop flanks underscore"
    (md "\u{3002}_a_\u{3002} x" = "\u{3002}a\u{3002} x");
  check "guillemets flank underscore"
    (md "\u{00ab}_a_\u{00bb} x" = "\u{00ab}a\u{00bb} x");
  check "em dash flanks underscore"
    (md "a\u{2014}_b_ c" = "a\u{2014}b c");
  check "nbsp is whitespace before underscore"
    (md "a\u{00a0}_b_ c" = "a\u{00a0}b c");
  check "nbsp is whitespace after underscore"
    (md "a _b_\u{00a0}c" = "a b\u{00a0}c");
  check "intraword underscore stays literal"
    (md "a_b_c" = "a_b_c");
  check "ascii punctuation flanking unchanged"
    (md "(_a_) *b*" = "(a) b")

(* --- URI autolink angle brackets --- *)
let () =
  check "angle inside uri autolink is literal"
    (md "<ab:<cd> x" = "<ab:<cd> x");
  check "plain uri autolink conceals"
    (md "<ab:cd> x" = "ab:cd x");
  check "email autolink conceals"
    (md "<foo@bar.baz> x" = "foo@bar.baz x")

(* --- bare autolink domain --- *)
let () =
  let linked text = contains (md ~color:true text) "\027[4;" in
  check "www valid domain links" (linked "www.example.com");
  check "www short tld links" (linked "www.example.c");
  check "www underscore in last segments stays plain"
    (not (linked "www.ex_ample.com"));
  check "www underscore before tld stays plain"
    (not (linked "www.example_.com"));
  check "underscore in an earlier segment links"
    (linked "http://sub_domain.example.com");
  check "scheme without period stays plain"
    (not (linked "http://x"));
  check "ftp without period stays plain" (not (linked "ftp://x"));
  check "scheme valid domain links" (linked "http://a.b");
  check "scheme port and path ride along"
    (linked "http://example.com:8080/a_b");
  check "scheme underscore domain stays plain"
    (not (linked "http://ex_ample.com"));
  check "bare scheme stays plain" (not (linked "http://"));
  check "bare www stays plain" (not (linked "www."))

(* --- generic details span covers the row only --- *)
let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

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

let spans ?(expanded_groups = []) part =
  let message =
    Message.assistant ~agent:"build" ~model ~time_completed:1L [ part ]
  in
  Tui_message.group_summary_spans ~color:false
    ~verbosity:Tui_message.High ~width:80 ~expanded_groups [ message ]

let () =
  let part =
    tool "custom"
      (Message.Completed
         {
           input = [ str "x" "1" ];
           content = [ Message.ToolText { text = "out\nmore" } ];
           metadata = None;
         })
  in
  let lines =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~expanded_keys:[ "details tool-1" ] part
  in
  check "expanded generic paints details" (List.length lines > 1);
  (match spans ~expanded_groups:[ "details tool-1" ] part with
   | [ span ] ->
       check "details span key" (span.span_key = "details tool-1");
       check "details span is the row only" (span.span_height = 1)
   | _ -> check "one details span" false);
  let failed =
    tool "custom"
      (Message.Error
         {
           input = [ str "x" "1" ];
           error =
             {
               Message.type_ = "x";
               message = "boom";
               status = None;
               retryAfterMs = None;
               response_body = None;
             };
           content =
             Some [ Message.ToolText { text = "out\nmore" } ];
           metadata = None;
         })
  in
  (match
     spans
       ~expanded_groups:[ "details tool-1"; "error tool-1" ]
       failed
   with
   | [ span ] ->
       check "error span key" (span.span_key = "error tool-1");
       check "error span is row plus error" (span.span_height = 2)
   | _ -> check "one error span" false);
  print_endline "test_par368 ok"
