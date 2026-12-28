(* par203: webfetch HTML entity decoding uses the full HTML5 named
   character reference table, matching the original's htmlparser2
   (core/src/tool/html-markdown.ts). Before this, tool_web carried a
   ~250-entry subset and capped entity names at 10 chars, so long or
   uncommon references stayed literal in fetched markdown/text. *)
open Ocaml_opencode_lib

let md = Tool_web.Webfetch.convert_html_to_markdown
let text = Tool_web.Webfetch.extract_text_from_html

let check name html expected =
  let actual = md html in
  if actual <> expected then
    failwith
      (Printf.sprintf "%s\n  html:     %S\n  expected: %S\n  actual:   %S"
         name html expected actual)

let () =
  (* table completeness: every entry resolves through lookup, sorted *)
  assert (Array.length Html_entities.table = 2125);
  Array.iter
    (fun (name, value) ->
      assert (Html_entities.lookup name = Some value))
    Html_entities.table;
  assert (Html_entities.lookup "notarealentity" = None);
  assert (Html_entities.lookup "" = None);
  (* longest HTML5 name (31 chars) previously exceeded the length cap *)
  check "longest name"
    "<p>&CounterClockwiseContourIntegral;</p>"
    "\xe2\x88\xb3";
  (* names outside the old subset: Greek, math, arrows, multi-codepoint *)
  check "greek/math/arrows"
    "<p>&Alpha;&beta;&sum;&infin;&rarr;&lArr;&ThickSpace;x</p>"
    "\xce\x91\xce\xb2\xe2\x88\x91\xe2\x88\x9e\xe2\x86\x92\xe2\x87\x90\
     \xe2\x81\x9f\xe2\x80\x8ax";
  (* two-codepoint reference *)
  check "multi codepoint" "<p>&NotEqualTilde;</p>"
    "\xe2\x89\x82\xcc\xb8";
  (* case sensitivity: &AMP; and &amp; both decode, &Amp; does not *)
  check "case" "<p>&AMP;&amp;&Amp;</p>" "&&&Amp;";
  (* unknown references stay literal *)
  check "unknown" "<p>&nosuchentity; &;</p>" "&nosuchentity; &;";
  (* previously supported subset still decodes identically *)
  check "legacy subset" "<p>&copy;&eacute;&mdash;&hellip;</p>"
    "\xc2\xa9\xc3\xa9\xe2\x80\x94\xe2\x80\xa6";
  (* numeric references: WHATWG C1 remap through windows-1252 *)
  check "numeric c1 remap" "<p>&#128;&#150;&#x9f;</p>"
    "\xe2\x82\xac\xe2\x80\x93\xc5\xb8";
  (* numeric invalid codepoints become U+FFFD *)
  check "numeric invalid" "<p>&#0;&#xD800;&#x110000;</p>"
    "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd";
  (* entities in attributes (link title) use the same table *)
  check "attribute entity"
    "<p><a href=\"https://example.com\" title=\"&Alpha; &sum;\">x</a></p>"
    "[x](https://example.com \"\xce\x91 \xe2\x88\x91\")";
  (* text extraction path shares the decoder *)
  assert (text "<p>&Omega;&asymp;</p>" = "\xce\xa9\xe2\x89\x88");
  print_endline "test_par203 ok"
