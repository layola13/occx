(* Completeness deepening round 59 (2026-12-25):
   utils/stream-parser execution本体, semantic 1:1 at
   52baeae.  Earlier rounds transcribed stream-parser/src
   whole as value-level parsers over supplied chunks
   (Codex_assistant_stream_parsing); this module executes
   the layer that shaping left as registered checks — the
   parsers driven chunk by chunk with per-push observable
   state (pending suffix holds, active-tag content growth,
   line-buffer tag detection, citation-then-plan ordering,
   UTF-8 rollback retaining the pre-push pending bytes),
   including every char-boundary split of a mixed
   citation/plan text and the finish-twice / push-after-
   finish reuse edges.  Overlap registered only: shaping
   from Codex_assistant_stream_parsing and
   Codex_encoding_utilities; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module A = Codex_assistant_stream_parsing

let registry =
  [
    "stream chunk default empty";
    "stream chunk is empty arms";
    "inline empty specs panic wording";
    "inline empty open delimiter panic wording";
    "inline empty close delimiter panic wording";
    "inline multiple tag types order";
    "inline longest opener same offset";
    "inline same length opener lowest index";
    "inline earlier opener beats longer later";
    "inline complete shorter opener activates before longer completes";
    "inline partial open suffix held from visible";
    "inline partial close suffix held from content";
    "inline active content grows across chunks";
    "inline non nested open inside content verbatim";
    "inline auto close at finish with pending suffix";
    "inline partial open at finish visible";
    "inline finish twice second empty";
    "inline push after finish fresh state";
    "inline non ascii delimiters split chunks";
    "inline every char boundary split same collect";
    "citation streams across boundaries per push";
    "citation partial open buffered per push";
    "citation auto closes unterminated";
    "citation partial open preserved at eof";
    "citation strip collects all";
    "citation non nested";
    "tagged buffers prefix until decided";
    "tagged extra text line rejected";
    "tagged indented tag line accepted";
    "tagged trailing whitespace tag line accepted";
    "tagged unicode whitespace slug trimmed";
    "tagged close without open is text";
    "tagged open while active is delta";
    "tagged finish partial open line starts and ends";
    "tagged finish partial close line ends";
    "tagged whitespace only line is text";
    "tagged crlf tag line slug trims carriage return";
    "tagged adjacent normal segments merge";
    "tagged adjacent delta segments merge";
    "plan streams segments and visible";
    "plan non tag line preserved";
    "plan closes unterminated on finish";
    "plan strip blocks";
    "plan extract last block wins";
    "plan extract none without block";
    "plan extract empty block some empty";
    "assistant citations across seed delta";
    "assistant plan after citation stripping";
    "assistant non plan mode plan tags visible";
    "assistant finish citation auto close then plan tail";
    "utf8 split code points across chunks";
    "utf8 rollback invalid continuation keeps pending";
    "utf8 rollback whole chunk valid prefix unseen";
    "utf8 incomplete at eof error";
    "utf8 into inner partial rejected";
    "utf8 into inner lossy drops partial";
    "utf8 error display wording";
    "utf8 validation error len table";
  ]

let registry_count = List.length registry

(* ---------- generic collect driver (upstream test helper) ---------- *)

let collect_chunks (parser : 'a A.stream_text_parser) chunks =
  let visible = Buffer.create 64 in
  let extracted = ref [] in
  List.iter
    (fun chunk ->
      let next = parser.push_str chunk in
      Buffer.add_string visible next.A.visible_text;
      extracted := !extracted @ next.A.extracted)
    chunks;
  let tail = parser.finish () in
  Buffer.add_string visible tail.A.visible_text;
  extracted := !extracted @ tail.A.extracted;
  { A.visible_text = Buffer.contents visible; A.extracted = !extracted }

type tag = Tag_a | Tag_b

let spec tag open_delimiter close_delimiter =
  { A.spec_tag = tag; A.open_delimiter; A.close_delimiter }

let ab_parser () =
  A.inline_hidden_tag_stream_parser
    (A.inline_hidden_tag_parser_new
       [ spec Tag_a "<a>" "</a>"; spec Tag_b "<b>" "</b>" ])

let extracted_pairs chunk =
  List.map
    (fun (tag : tag A.extracted_inline_tag) -> (tag.A.tag, tag.A.content))
    chunk.A.extracted

let panic_message f =
  try
    ignore (f ());
    None
  with Invalid_argument message -> Some message

(* Every char-boundary two-way split collects identically to
   the single push (upstream boundary sweep, non-ASCII
   delimiters and content included). *)
let boundary_sweep_agrees () =
  let specs =
    [
      spec Tag_a "<a>" "</a>";
      spec Tag_b "<\xc3\xa9>" "</\xc3\xa9>";
    ]
  in
  let text =
    "\xe5\x89\x8d<a>one</a>\xe4\xb8\xad<\xc3\xa9>\xe4\xba\x8c</\xc3\xa9><a></a>\xe5\xbe\x8c<\xc3\xa9>unfinished"
  in
  let expected =
    collect_chunks
      (A.inline_hidden_tag_stream_parser
         (A.inline_hidden_tag_parser_new specs))
      [ text ]
  in
  let n = String.length text in
  let rec go i =
    if i > n then true
    else if not (A.is_char_boundary text i) then go (i + 1)
    else
      collect_chunks
        (A.inline_hidden_tag_stream_parser
           (A.inline_hidden_tag_parser_new specs))
        [ String.sub text 0 i; String.sub text i (n - i) ]
      = expected
      && go (i + 1)
  in
  go 0
  && expected.A.visible_text
     = "\xe5\x89\x8d\xe4\xb8\xad\xe5\xbe\x8c"
  && extracted_pairs expected
     = [
         (Tag_a, "one");
         (Tag_b, "\xe4\xba\x8c");
         (Tag_a, "");
         (Tag_b, "unfinished");
       ]

let plan_segments_of chunks =
  let parser = A.proposed_plan_parser_new () in
  let collected =
    collect_chunks (A.proposed_plan_stream_text_parser parser) chunks
  in
  (collected.A.visible_text, collected.A.extracted)

let production_agrees () =
  registry_count = 58
  && A.stream_text_chunk_is_empty A.stream_text_chunk_default
  && not
       (A.stream_text_chunk_is_empty
          { A.visible_text = "x"; A.extracted = [] })
  && not
       (A.stream_text_chunk_is_empty
          { A.visible_text = ""; A.extracted = [ 1 ] })
  && panic_message (fun () -> A.inline_hidden_tag_parser_new [])
     = Some "InlineHiddenTagParser requires at least one tag spec"
  && panic_message (fun () ->
         A.inline_hidden_tag_parser_new [ spec Tag_a "" "</a>" ])
     = Some "InlineHiddenTagParser requires non-empty open delimiters"
  && panic_message (fun () ->
         A.inline_hidden_tag_parser_new [ spec Tag_a "<a>" "" ])
     = Some "InlineHiddenTagParser requires non-empty close delimiters"
  && (let out = collect_chunks (ab_parser ()) [ "1<a>x</a>2<b>y</b>3" ] in
      out.A.visible_text = "123"
      && extracted_pairs out = [ (Tag_a, "x"); (Tag_b, "y") ])
  && (let parser =
        A.inline_hidden_tag_stream_parser
          (A.inline_hidden_tag_parser_new
             [ spec Tag_a "<a>" "</a>"; spec Tag_b "<ab>" "</ab>" ])
      in
      let out = collect_chunks parser [ "x<ab>y</ab>z" ] in
      out.A.visible_text = "xz"
      && extracted_pairs out = [ (Tag_b, "y") ])
  && (let parser =
        A.inline_hidden_tag_stream_parser
          (A.inline_hidden_tag_parser_new
             [ spec Tag_a "<a>" "</a>"; spec Tag_b "<a>" "</b>" ])
      in
      let out = collect_chunks parser [ "<a>x</a>" ] in
      extracted_pairs out = [ (Tag_a, "x") ])
  && (let parser =
        A.inline_hidden_tag_stream_parser
          (A.inline_hidden_tag_parser_new
             [ spec Tag_a "<long>" "</long>"; spec Tag_b "<b>" "</b>" ])
      in
      let out = collect_chunks parser [ "<b>y</b><long>x</long>" ] in
      extracted_pairs out = [ (Tag_b, "y"); (Tag_a, "x") ])
  (* A complete shorter opener activates immediately even
     though a longer opener sharing its prefix could still
     complete in a later chunk: upstream find_next_open only
     sees complete openers in the current pending. *)
  && (let parser =
        A.inline_hidden_tag_stream_parser
          (A.inline_hidden_tag_parser_new
             [ spec Tag_a "<a" "</a>"; spec Tag_b "<ab>" "</ab>" ])
      in
      let first = parser.push_str "x<a" in
      let rest = collect_chunks parser [ "b>y</a>z" ] in
      first.A.visible_text = "x" && first.A.extracted = []
      && rest.A.visible_text = "z"
      && extracted_pairs rest = [ (Tag_a, "b>y") ])
  && (let parser = A.citation_stream_parser_new () in
      let first = A.citation_push_str parser "abc <oai-mem-" in
      first.A.visible_text = "abc " && first.A.extracted = []
      && (let second =
            A.citation_push_str parser "citation>x</oai-mem-citation>z"
          in
          second.A.visible_text = "z" && second.A.extracted = [ "x" ])
      && A.stream_text_chunk_is_empty (A.citation_finish parser))
  && (let parser = ab_parser () in
      let first = parser.push_str "<a>xy</" in
      first.A.visible_text = "" && first.A.extracted = []
      && (let second = parser.push_str "a>z" in
          second.A.visible_text = "z"
          && extracted_pairs second = [ (Tag_a, "xy") ]))
  && (let parser = ab_parser () in
      let chunks =
        List.map parser.push_str [ "<a>o"; "n"; "e</a>" ]
      in
      List.map (fun c -> c.A.visible_text) chunks = [ ""; ""; "" ]
      && extracted_pairs (List.nth chunks 2) = [ (Tag_a, "one") ])
  && A.strip_citations
       "a<oai-mem-citation>x<oai-mem-citation>y</oai-mem-citation>z</oai-mem-citation>b"
     = ("az</oai-mem-citation>b", [ "x<oai-mem-citation>y" ])
  && (let parser = ab_parser () in
      let _ = parser.push_str "<a>tail</" in
      let tail = parser.finish () in
      extracted_pairs tail = [ (Tag_a, "tail</") ]
      && A.stream_text_chunk_is_empty (parser.finish ()))
  && A.strip_citations "hello <oai-mem-" = ("hello <oai-mem-", [])
  && (let parser = ab_parser () in
      let _ = collect_chunks parser [ "<a>x</a>" ] in
      let out = collect_chunks parser [ "y<b>z</b>" ] in
      out.A.visible_text = "y"
      && extracted_pairs out = [ (Tag_b, "z") ])
  && (let parser =
        A.inline_hidden_tag_stream_parser
          (A.inline_hidden_tag_parser_new
             [ spec Tag_a "<\xc3\xa9>" "</\xc3\xa9>" ])
      in
      let out =
        collect_chunks parser
          [ "a<"; "\xc3\xa9>\xe4\xb8\xad</"; "\xc3\xa9>b" ]
      in
      out.A.visible_text = "ab"
      && extracted_pairs out = [ (Tag_a, "\xe4\xb8\xad") ])
  && boundary_sweep_agrees ()
  && (let parser = A.assistant_text_stream_parser_new false in
      let seeded = A.assistant_push_str parser "hello <oai-mem-citation>doc" in
      let parsed = A.assistant_push_str parser "1</oai-mem-citation> world" in
      let tail = A.assistant_finish parser in
      seeded.A.assistant_visible_text = "hello "
      && seeded.A.citations = []
      && parsed.A.assistant_visible_text = " world"
      && parsed.A.citations = [ "doc1" ]
      && A.assistant_text_chunk_is_empty tail)
  && A.strip_citations "x<oai-mem-citation>source" = ("x", [ "source" ])
  && A.strip_citations
       "a<oai-mem-citation>one</oai-mem-citation>b<oai-mem-citation>two</oai-mem-citation>c"
     = ("abc", [ "one"; "two" ])
  && plan_segments_of [ "<prop"; "osed_plan>\nline\n</proposed_plan>\n" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "line\n";
           A.Proposed_plan_end;
         ] )
  && plan_segments_of [ "  <proposed_plan> extra\n" ]
     = ( "  <proposed_plan> extra\n",
         [ A.Plan_normal "  <proposed_plan> extra\n" ] )
  && plan_segments_of [ "  <proposed_plan>  \n- s\n</proposed_plan>\n" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "- s\n";
           A.Proposed_plan_end;
         ] )
  && plan_segments_of
       [ "\xc2\xa0<proposed_plan>\xe3\x80\x80\nx\n</proposed_plan>\n" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "x\n";
           A.Proposed_plan_end;
         ] )
  && plan_segments_of [ "</proposed_plan>\n" ]
     = ("</proposed_plan>\n", [ A.Plan_normal "</proposed_plan>\n" ])
  && plan_segments_of
       [ "<proposed_plan>\n<proposed_plan>\n</proposed_plan>\n" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "<proposed_plan>\n";
           A.Proposed_plan_end;
         ] )
  && plan_segments_of [ "<proposed_plan>" ]
     = ("", [ A.Proposed_plan_start; A.Proposed_plan_end ])
  && plan_segments_of [ "<proposed_plan>\nx\n</proposed_plan>" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "x\n";
           A.Proposed_plan_end;
         ] )
  && plan_segments_of [ "  \n" ] = ("  \n", [ A.Plan_normal "  \n" ])
  && plan_segments_of [ "<proposed_plan>\r\nx\r\n</proposed_plan>\r\n" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "x\r\n";
           A.Proposed_plan_end;
         ] )
  && plan_segments_of [ "ab\ncd" ]
     = ("ab\ncd", [ A.Plan_normal "ab\ncd" ])
  && plan_segments_of [ "<proposed_plan>\n- a\n- b\n</proposed_plan>\n" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "- a\n- b\n";
           A.Proposed_plan_end;
         ] )
  && plan_segments_of
       [ "Intro text\n<prop"; "osed_plan>\n- step 1\n"; "</proposed_plan>\nOutro" ]
     = ( "Intro text\nOutro",
         [
           A.Plan_normal "Intro text\n";
           A.Proposed_plan_start;
           A.Proposed_plan_delta "- step 1\n";
           A.Proposed_plan_end;
           A.Plan_normal "Outro";
         ] )
  && plan_segments_of [ "<proposed_plan>\n- step 1\n" ]
     = ( "",
         [
           A.Proposed_plan_start;
           A.Proposed_plan_delta "- step 1\n";
           A.Proposed_plan_end;
         ] )
  && A.strip_proposed_plan_blocks
       "before\n<proposed_plan>\n- step\n</proposed_plan>\nafter"
     = "before\nafter"
  && A.extract_proposed_plan_text
       "<proposed_plan>\nfirst\n</proposed_plan>\nmid\n<proposed_plan>\nsecond\n</proposed_plan>\n"
     = Some "second\n"
  && A.extract_proposed_plan_text "no plan here" = None
  && A.extract_proposed_plan_text "<proposed_plan>\n</proposed_plan>\n"
     = Some ""
  && (let parser = A.assistant_text_stream_parser_new true in
      let seeded = A.assistant_push_str parser "Intro\n<proposed" in
      let parsed =
        A.assistant_push_str parser
          "_plan>\n- step <oai-mem-citation>doc</oai-mem-citation>\n"
      in
      let tail = A.assistant_push_str parser "</proposed_plan>\nOutro" in
      let finish = A.assistant_finish parser in
      seeded.A.assistant_visible_text = "Intro\n"
      && seeded.A.plan_segments = [ A.Plan_normal "Intro\n" ]
      && parsed.A.assistant_visible_text = ""
      && parsed.A.citations = [ "doc" ]
      && parsed.A.plan_segments
         = [ A.Proposed_plan_start; A.Proposed_plan_delta "- step \n" ]
      && tail.A.assistant_visible_text = "Outro"
      && tail.A.plan_segments
         = [ A.Proposed_plan_end; A.Plan_normal "Outro" ]
      && A.assistant_text_chunk_is_empty finish)
  && (let parser = A.assistant_text_stream_parser_new false in
      let out =
        A.assistant_push_str parser "<proposed_plan>\nx\n</proposed_plan>\n"
      in
      out.A.assistant_visible_text
      = "<proposed_plan>\nx\n</proposed_plan>\n"
      && out.A.plan_segments = [])
  (* finish: the citation auto-close flush is parsed as
     visible text first, then the plan tail appends. *)
  && (let parser = A.assistant_text_stream_parser_new true in
      let pushed =
        A.assistant_push_str parser
          "<proposed_plan>\n- s <oai-mem-citation>doc"
      in
      let tail = A.assistant_finish parser in
      pushed.A.plan_segments
      = [ A.Proposed_plan_start; A.Proposed_plan_delta "- s " ]
      && tail.A.citations = [ "doc" ]
      && tail.A.assistant_visible_text = ""
      && tail.A.plan_segments = [ A.Proposed_plan_end ])
  && (let parser =
        A.utf8_stream_parser_new
          (A.citation_stream_text_parser (A.citation_stream_parser_new ()))
      in
      match
        ( A.utf8_push_bytes parser "A\xc3",
          A.utf8_push_bytes parser "\xa9<oai-mem-citation>\xe4" )
      with
      | Ok first, Ok second -> (
          first.A.visible_text = "A" && second.A.visible_text = "\xc3\xa9"
          &&
          match A.utf8_push_bytes parser "\xb8\xad</oai-mem-citation>Z" with
          | Ok third ->
              third.A.visible_text = "Z"
              && third.A.extracted = [ "\xe4\xb8\xad" ]
              && A.utf8_finish parser
                 = Ok { A.visible_text = ""; A.extracted = [] }
          | Error _ -> false)
      | _ -> false)
  && (let parser =
        A.utf8_stream_parser_new
          (A.citation_stream_text_parser (A.citation_stream_parser_new ()))
      in
      match A.utf8_push_bytes parser "\xc3" with
      | Ok first ->
          A.stream_text_chunk_is_empty first
          && A.utf8_push_bytes parser "("
             = Error (A.Invalid_utf8 { valid_up_to = 0; error_len = 1 })
          && (match A.utf8_push_bytes parser "\xa9x" with
              | Ok second -> second.A.visible_text = "\xc3\xa9x"
              | Error _ -> false)
      | Error _ -> false)
  && (let parser =
        A.utf8_stream_parser_new
          (A.citation_stream_text_parser (A.citation_stream_parser_new ()))
      in
      A.utf8_push_bytes parser "ok\xff"
      = Error (A.Invalid_utf8 { valid_up_to = 2; error_len = 1 })
      && (match A.utf8_push_bytes parser "!" with
          | Ok next -> next.A.visible_text = "!"
          | Error _ -> false))
  && (let parser =
        A.utf8_stream_parser_new
          (A.citation_stream_text_parser (A.citation_stream_parser_new ()))
      in
      match A.utf8_push_bytes parser "\xe2\x82" with
      | Ok out ->
          A.stream_text_chunk_is_empty out
          && A.utf8_finish parser = Error A.Incomplete_utf8_at_eof
      | Error _ -> false)
  && (let parser =
        A.utf8_stream_parser_new
          (A.citation_stream_text_parser (A.citation_stream_parser_new ()))
      in
      ignore (A.utf8_push_bytes parser "\xc3");
      match A.utf8_into_inner parser with
      | Error A.Incomplete_utf8_at_eof -> true
      | _ -> false)
  && (let parser =
        A.utf8_stream_parser_new
          (A.citation_stream_text_parser (A.citation_stream_parser_new ()))
      in
      ignore (A.utf8_push_bytes parser "\xc3");
      A.stream_text_chunk_is_empty ((A.utf8_into_inner_lossy parser).finish ()))
  && A.utf8_stream_parser_error_display
       (A.Invalid_utf8 { valid_up_to = 2; error_len = 1 })
     = "invalid UTF-8 in streamed bytes at offset 2 (error length 1)"
  && A.utf8_stream_parser_error_display A.Incomplete_utf8_at_eof
     = "incomplete UTF-8 code point at end of stream"
  && List.for_all
       (fun (input, verdict) -> A.validate_utf8 input = verdict)
       [
         ("", A.Utf8_valid);
         ("plain", A.Utf8_valid);
         ("\xc2\x80", A.Utf8_valid);
         ("\xdf\xbf", A.Utf8_valid);
         ("\xe0\xa0\x80", A.Utf8_valid);
         ("\xed\x9f\xbf", A.Utf8_valid);
         ("\xee\x80\x80", A.Utf8_valid);
         ("\xf0\x90\x80\x80", A.Utf8_valid);
         ("\xf4\x8f\xbf\xbf", A.Utf8_valid);
         ("\xc0\x80", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\xc1\xbf", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\x80", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\xff", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\xe0\x80\x80", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\xed\xa0\x80", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\xf0\x8f\x80\x80", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\xf4\x90\x80\x80", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("\xf5\x80\x80\x80", A.Utf8_invalid { valid_up_to = 0; error_len = 1 });
         ("a\xe2(\xa1", A.Utf8_invalid { valid_up_to = 1; error_len = 1 });
         ("a\xe2\x82(", A.Utf8_invalid { valid_up_to = 1; error_len = 2 });
         ("a\xf0\x9f\x92(", A.Utf8_invalid { valid_up_to = 1; error_len = 3 });
         ("\xc3", A.Utf8_incomplete { valid_up_to = 0 });
         ("ab\xe2\x82", A.Utf8_incomplete { valid_up_to = 2 });
         ("ab\xf0\x9f\x92", A.Utf8_incomplete { valid_up_to = 2 });
       ]
