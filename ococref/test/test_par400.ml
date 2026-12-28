(* par400: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view}.tsx,
   util/{tool-display,collapse-tool-output,diff,filetype,locale,
   todo}.ts, ui/{link,file-path,session-link}.tsx,
   context/thinking.ts; original read as text only, markdown
   follows the CommonMark/GFM engine OpenTUI ships).

   Gaps fixed:
   - strip_ansi (strip-ansi/ansi-regex) stripped any CSI/OSC
     body to its final byte or BEL/ST terminator.  The regex
     only finishes the sequences it can spell: a cursor-style
     ESC [ 1 SP q strips only ESC [ 1, a soft reset ESC [ ! p
     and a lone ESC [ stay whole, a private ESC [ > 4 ; 2 m
     strips only ESC [ >, an OSC title with a space or an ST
     terminator strips only the prefix the regex reaches,
     and the BEL alternative also eats a following BEL after
     a plain SGR.  Bare escapes keep their single final
     (ESC ) 0 / ESC 7 strip without eating the next letter,
     as in par392 and the Rust frontend).  Tool output and
     error rows now strip as upstream.
   - parseHttpUrl (util/tool-display.ts) and the user-prompt
     link ranges (ui/link.tsx urlRanges) accepted hosts
     URL.parse rejects: a domain ending in a number is parsed
     as IPv4, so 999.1.1.1, example.123, 1.2.65536,
     4294967296, 0x100000000, 1..2.3 and a percent-encoded
     999 reject, as does a percent-decoded forbidden code
     point (%2f, %25, %20).  Execute-call URL shortening and
     prompt link styling no longer fire for them; 0x7f.1,
     0177.0.0.1, a trailing dot and percent-encoded letters
     stay valid.
   - webSearchProviderName's JS provider[0].toUpperCase()
     left whole blocks lowercase: Latin digraphs, Greek
     tonos/symbol/ypogegrammeni letters, Latin Extended
     Additional, Armenian ligatures, Cherokee small ye..yi,
     Glagolitic, Coptic, Georgian supplement and Cyrillic
     Extended-B now uppercase as upstream.
   - splitAddedPatch (util/diff.ts) with count 0 and a body
     that is exactly the no-newline marker returns zero
     chunks upstream (the marker pops, leaving zero lines);
     the replica returned None.  An empty body still rejects.

   Rescanned without further provable gap: a ~70-case markdown
   probe (code spans, hard breaks, entities, autolinks,
   headings, list interruption, fences, HTML blocks, lazy
   quotes, reference/footnote definitions as OpenTUI shows
   them, tables, tasks, source mode), tool rows for every
   display kind, activity/exploration summaries, notice and
   compaction rows, diff hunks and the filetype table.
   Left as known gap: ui/session-link.ts session mentions in
   assistant markdown, as recorded in par384. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par400: " ^ name)
let join = String.concat "\n"
let esc = "\027"
let bel = "\007"

(* --- strip_ansi: ansi-regex exactness --- *)
let () =
  let strip = Tui_util.strip_ansi in
  check "sgr" (strip (esc ^ "[31mred" ^ esc ^ "[0m") = "red");
  check "sgr 256" (strip (esc ^ "[38;5;196mred") = "red");
  check "sgr colon" (strip (esc ^ "[58;2::1:2:3mred") = "red");
  check "private mode" (strip (esc ^ "[?25lhide") = "hide");
  check "osc title" (strip (esc ^ "]0;title" ^ bel ^ "hello") = "hello");
  check "osc8" (strip (esc ^ "]8;;http://x" ^ bel ^ "link") = "link");
  check "charset" (strip (esc ^ "(Bhello") = "hello");
  check "charset g1" (strip (esc ^ ")0hello") = "hello");
  check "save cursor" (strip (esc ^ "7hello") = "hello");
  check "alignment" (strip (esc ^ "#8hello") = "hello");
  check "esc bel" (strip (esc ^ bel ^ "hello") = "hello");
  check "sgr then bel eaten"
    (strip (esc ^ "[31m" ^ bel ^ "hello") = "hello");
  (* sequences the regex cannot finish stay as typed *)
  check "cursor style prefix only"
    (strip (esc ^ "[1 qhello") = " qhello");
  check "soft reset stays" (strip (esc ^ "[!phello") = esc ^ "[!phello");
  check "lone csi stays" (strip ("hi" ^ esc ^ "[") = "hi" ^ esc ^ "[");
  check "csi question stays"
    (strip ("hi" ^ esc ^ "[?") = "hi" ^ esc ^ "[?");
  check "private params stay"
    (strip (esc ^ "[>4;2mhello") = "4;2mhello");
  check "osc space title prefix"
    (strip (esc ^ "]0;my title" ^ bel ^ "hello")
     = "y title" ^ bel ^ "hello");
  check "osc st prefix"
    (strip (esc ^ "]0;title" ^ esc ^ "\\hello")
     = "itle" ^ esc ^ "\\hello");
  check "unterminated csi digit final"
    (strip ("hi" ^ esc ^ "[31") = "hi");
  check "unterminated csi semicolon"
    (strip ("hi" ^ esc ^ "[31;") = "hi;");
  check "c1 csi" (strip "\194\15531mred" = "red");
  check "c1 cursor style prefix only"
    (strip "\194\1551 qred" = " qred");
  check "width cursor style"
    (Tui_util.string_width (esc ^ "[1 qred") = 5);
  check "width sgr" (Tui_util.string_width (esc ^ "[31mred") = 3)

(* --- tool rows: shell output with an unfinishable sequence --- *)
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

let () =
  let shell output =
    tool "shell"
      (Message.Completed
         {
           input = [ str "command" "run" ];
           content = [ Message.ToolText { text = output } ];
           metadata = None;
         })
  in
  let lines output =
    join
      (Tui_message.tool_part_lines ~color:false ~width:80 (shell output))
  in
  let contains haystack needle =
    let rec go i =
      i + String.length needle <= String.length haystack
      && (String.sub haystack i (String.length needle) = needle
         || go (i + 1))
    in
    go 0
  in
  check "shell sgr stripped" (contains (lines (esc ^ "[31mred")) "red");
  check "shell private params kept"
    (contains (lines (esc ^ "[>4;2mred")) "4;2mred")

(* --- parse_http_url: IPv4 and decoded-forbidden hosts --- *)
let () =
  let url value = Tui_message.parse_http_url value in
  let ok value = url value <> None in
  check "plain host" (ok "https://example.com/a/b");
  check "ipv4" (ok "https://127.0.0.1/a/b");
  check "ipv4 hex" (ok "https://0x7f.1/a/b");
  check "ipv4 octal" (ok "https://0177.0.0.1/a/b");
  check "ipv4 trailing dot" (ok "https://127.0.0.1./a/b");
  check "ipv4 max" (ok "https://4294967295/a/b");
  check "domain trailing dot" (ok "https://example.com./a/b");
  check "percent letters" (ok "https://%65xample.com/a/b");
  check "percent utf8" (ok "https://%c3%bc.example/a/b");
  check "numeric label not last" (ok "https://123.example.com/a/b");
  check "hex label not number" (ok "https://0xg.example/a/b");
  check "ipv4 overflow part" (not (ok "https://999.1.1.1/a/b"));
  check "domain ends in number" (not (ok "https://example.123/a/b"));
  check "ipv4 three part overflow" (not (ok "https://1.2.65536/a/b"));
  check "ipv4 single overflow" (not (ok "https://4294967296/a/b"));
  check "ipv4 hex overflow" (not (ok "https://0x100000000/a/b"));
  check "ipv4 empty part" (not (ok "https://1..2.3/a/b"));
  check "ipv4 five parts" (not (ok "https://1.2.3.4.5/a/b"));
  check "ipv4 bad octal" (not (ok "https://08.1.1.1/a/b"));
  check "percent ipv4 overflow"
    (not (ok "https://%39%39%39.1.1.1/a/b"));
  check "fullwidth ipv4 overflow"
    (not (ok "https://\u{ff19}\u{ff19}\u{ff19}.1.1.1/a/b"));
  check "ideographic dot ipv4 overflow"
    (not (ok "https://999\u{3002}1.1.1/a/b"));
  check "decoded slash" (not (ok "https://example%2f.com/a/b"));
  check "decoded percent" (not (ok "https://example%25.com/a/b"));
  check "decoded space" (not (ok "https://example%20.com/a/b"));
  check "decoded control" (not (ok "https://example%01.com/a/b"));
  check "decoded invalid utf8" (not (ok "https://example%ff.com/a/b"));
  check "bad percent no crash" (not (ok "https://example%zz.com/a/b"))

(* --- websearch provider uppercase --- *)
let () =
  let name provider = Tui_message.web_search_provider_name (Some provider) in
  check "provider plain" (name "exa" = "Exa");
  check "provider opencode" (name "opencode" = "OpenCode");
  check "provider digraph" (name "\u{1f3}abc" = "\u{1f1}abc");
  check "provider digraph titlecase" (name "\u{1c5}abc" = "\u{1c4}abc");
  check "provider greek tonos" (name "\u{3ac}abc" = "\u{386}abc");
  check "provider greek ypogegrammeni"
    (name "\u{1f80}abc" = "\u{1f08}\u{399}abc");
  check "provider latin additional" (name "\u{1e01}abc" = "\u{1e00}abc");
  check "provider latin vietnamese" (name "\u{1ea1}abc" = "\u{1ea0}abc");
  check "provider armenian ligature"
    (name "\u{587}abc" = "\u{535}\u{552}abc");
  check "provider armenian fb13"
    (name "\u{fb13}abc" = "\u{544}\u{546}abc");
  check "provider cherokee" (name "\u{13f8}abc" = "\u{13f0}abc");
  check "provider glagolitic" (name "\u{2c30}abc" = "\u{2c00}abc");
  check "provider coptic" (name "\u{2c81}abc" = "\u{2c80}abc");
  check "provider georgian supplement"
    (name "\u{2d00}abc" = "\u{10a0}abc");
  check "provider cyrillic ext b" (name "\u{a641}abc" = "\u{a640}abc");
  check "provider cyrillic combining stays"
    (name "\u{a66f}abc" = "\u{a66f}abc");
  check "provider astral stays"
    (name "\u{10428}abc" = "\u{10428}abc")

(* --- split_added_patch count 0 --- *)
let () =
  let split = Tui_util.split_added_patch in
  check "count zero marker only"
    (split "@@ -0,0 +1,0 @@\n\\ No newline at end of file" 128
     = Some []);
  check "count zero marker trailing newline"
    (split "@@ -0,0 +1,0 @@\n\\ No newline at end of file\n" 128
     = Some []);
  check "count zero empty body"
    (split "@@ -0,0 +1,0 @@\n" 128 = None);
  check "count zero blank body"
    (split "@@ -0,0 +1,0 @@\n\n" 128 = None);
  check "count zero plus line"
    (split "@@ -0,0 +1,0 @@\n+x\n\\ No newline at end of file" 128
     = None);
  check "count two still splits"
    (match split "@@ -0,0 +1,2 @@\n+one\n+two" 128 with
     | Some [ chunk ] -> chunk.Tui_util.rows = 2
     | _ -> false)
