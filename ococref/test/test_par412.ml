(* par412: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view,
   dialog-timeline,dialog-message}.tsx, util/{tool-display,
   collapse-tool-output,locale,find,message-navigation,
   media,model}.ts, ui/{link,file-path}.tsx;
   packages/util/src/{session-turn,execute-output}.ts;
   cli-rs routes/session/{tools,messages}/*.rs checked where
   the replica already follows it; original read as text
   only, never compiled or run).

   Gap fixed:
   - Markdown email autolink (CommonMark autolink form, as
     the replica's valid_autolink comment states): the domain
     needs at least one dot, so <foo@bar> is literal text.
     The replica accepted a single domain label and rendered
     it as a link, dropping the angle brackets.

   Rescanned without a further provable gap: markdown blocks
   and inline (emphasis nesting, code-span run matching,
   link destination/title forms, reference/footnote
   definitions shown verbatim, entities, hard/soft breaks,
   ATX/setext, fences, lists/task items, blockquotes, HTML
   blocks, tables incl. code-span pipes, strikethrough,
   bare URL/email autolinks), reasoning content/summary,
   exploration/activity summaries, grouping paths, rows
   projection, session-turn duration/tps/cache, compaction/
   revert/notice/switch/user rows and chips, assistant
   footer gates, retry and free-limit notices, timeline and
   message dialogs, media collection, and tool rows for
   every display kind (shell incl. background hiding and
   empty shellID counting as present per cli-rs shell.rs,
   execute and its dialog, generic, read/glob/grep counts,
   webfetch/websearch provider naming, skill, question,
   todo, subagent, edit/apply-patch/write, diagnostics).
   Left unproven from source text alone: strikethrough
   downgrade of an unmatched ~~ opener to a single-~ span
   (~~foo ~~ renders ~ + struck "foo ~", matching marked's
   regex behaviour but not cmark-gfm) and lazy continuation
   of an ordered list item after a paragraph line. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par412: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let render text =
  String.concat "\n"
    (Tui_message.text_part_lines ~color:false ~width:60 text)

(* --- email autolink: the domain needs a dot --- *)
let () =
  check "single-label domain stays literal"
    (contains (render "<foo@bar>") "<foo@bar>");
  check "dotted domain autolinks"
    (let out = render "<foo@bar.baz>" in
     contains out "foo@bar.baz" && not (contains out "<foo@bar.baz>"));
  check "trailing dot stays literal"
    (contains (render "<foo@bar.baz.>") "<foo@bar.baz.>");
  check "label starting with hyphen stays literal"
    (contains (render "<foo@-bar.baz>") "<foo@-bar.baz>");
  check "label ending with hyphen stays literal"
    (contains (render "<foo@bar-.baz>") "<foo@bar-.baz>");
  check "underscore in domain stays literal"
    (contains (render "<foo@bar_baz.qux>") "<foo@bar_baz.qux>");
  check "empty label stays literal"
    (contains (render "<foo@bar..baz>") "<foo@bar..baz>");
  check "plus addressing autolinks"
    (let out = render "<foo+tag@bar.baz>" in
     contains out "foo+tag@bar.baz"
     && not (contains out "<foo+tag@bar.baz>"))

(* --- URI autolink neighbours unchanged --- *)
let () =
  check "https autolink"
    (let out = render "<https://example.com/x>" in
     contains out "https://example.com/x"
     && not (contains out "<https://example.com/x>"));
  check "one-char scheme stays literal"
    (contains (render "<a:b>") "<a:b>");
  check "two-char scheme autolinks"
    (let out = render "<ab:c>" in
     contains out "ab:c" && not (contains out "<ab:c>"))
