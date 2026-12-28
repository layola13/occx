(* par468: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view,rows,
   find,activity-summary,dialog-execute}.tsx/ts,
   util/{tool-display,collapse-tool-output,locale,todo,
   path-format,filetype}.ts, ui/{link,session-link}.tsx,
   component/media/model.ts, context/thinking.ts; original read
   as text only, never compiled or run).

   Gap fixed: bracketed IPv6 hosts in the URL.parse/canParse
   check shared by user-prompt URL links (ui/link.tsx
   urlRanges) and execute-call URL shortening
   (util/tool-display.ts fitExecuteCallSummary, whose
   parseHttpUrl gates on URL.parse).  The replica only
   charset-checked the bracket contents (hex, colon, dot,
   percent), so hosts the original rejects still linked in
   the prompt and still shortened in execute summaries:
   [::ffff:256.0.0.1] (dotted-quad part past 255),
   [1:2:3:4:5:6:7:8:9] (nine pieces), [12345::] (piece past
   four hex digits), [1::2::3] (two compressions), [::1.2.3]
   (short dotted quad), [fe80::1%25eth0] (zone id), and junk
   after the bracket ([::1]junk:80).  The check is now the
   WHATWG IPv6 parser: eight pieces, one "::" standing for
   at least one piece, an optional dotted-quad tail of four
   decimal parts 0-255 without leading zeros counting as two
   pieces, and only an optional :port after the bracket.

   Rescanned without further provable gaps: markdown probe
   (code spans, task/strike, headings, setext, ordered-list
   interruption, tables, footnotes, autolinks, entities,
   escapes, breaks, emphasis, fences, inline HTML, reference
   definitions as OpenTUI shows them, source mode), tool rows
   for every display kind incl. empty-string truthiness,
   activity/exploration/reasoning groups, rows projection
   (synthetic drop, idle error dedup, terminal footer),
   find parts/pattern, notice/compaction/switch rows, user
   chips and visible-image dedup, execute dialog status.
   Left as known gap: ui/session-link.ts session mentions. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par468: " ^ name)

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i = i + m <= n && (String.sub hay i m = needle || go (i + 1)) in
  m = 0 || go 0

(* ui/link.tsx urlRanges: a user-prompt URL links (underlined)
   only when URL.canParse accepts the stripped href *)
let linked url =
  let lines =
    Tui_message.user_lines ~color:true ~width:200
      (Message.user ("see " ^ url ^ " end"))
    |> String.concat "\n"
  in
  contains lines ("\027[4;" )

(* util/tool-display.ts fitExecuteCallSummary: an overflowing
   summary shortens only a URL URL.parse accepts *)
let fit url =
  Tui_message.fit_execute_call_summary "fetch" [ ("url", url) ] 30

let shortened url = fit url <> "fetch [url=" ^ url ^ "]"

let () =
  (* --- valid IPv6 hosts still link and shorten --- *)
  List.iter
    (fun host ->
      let url = "https://[" ^ host ^ "]/alpha/beta/gamma" in
      check ("valid ipv6 links " ^ host) (linked url);
      check ("valid ipv6 shortens " ^ host) (shortened url))
    [
      "::";
      "::1";
      "1::";
      "1:2:3:4:5:6:7:8";
      "1:2:3:4:5:6:7::";
      "::1:2:3:4:5:6:7";
      "fe80::1";
      "::ffff:127.0.0.1";
      "1:2:3:4:5:6:1.2.3.4";
      "1:2:3:4:5::1.2.3.4";
      "::ffff:0:0";
      "ABCD:ef01:2345:6789:abcd:ef01:2345:6789";
    ];
  check "ipv6 with port links" (linked "https://[::1]:8080/x");
  check "ipv6 empty port links" (linked "https://[::1]:/x");
  check "ipv6 userinfo links" (linked "https://user@[::1]/x");

  (* --- invalid IPv6 hosts neither link nor shorten --- *)
  List.iter
    (fun host ->
      let url = "https://[" ^ host ^ "]/alpha/beta/gamma" in
      check ("invalid ipv6 not linked " ^ host) (not (linked url));
      check ("invalid ipv6 not shortened " ^ host) (not (shortened url)))
    [
      "::ffff:256.0.0.1";
      "::ffff:1.2.3.256";
      "1:2:3:4:5:6:7:8:9";
      "1:2:3:4:5:6:7";
      "12345::";
      "1::2::3";
      ":::";
      "1:::2";
      ":1:2:3:4:5:6:7:8";
      "1:2:3:4:5:6:7:8:";
      "1:2:3:4:5:6:7:8::";
      "::1:2:3:4:5:6:7:8";
      "::1.2.3";
      "::1.2.3.4.5";
      "::01.2.3.4";
      "1:2:3:4:5:6:7:1.2.3.4";
      "1:2:3:4:5:6::1.2.3.4";
      "fe80::1%25eth0";
      "fe80::1%eth0";
      "::ffff:0x7f.1";
      "gggg::1";
      "1.2.3.4";
      "foo";
      "";
    ];
  (* junk between the bracket and the port is no host *)
  check "bracket junk not linked" (not (linked "https://[::1]junk/x"));
  check "bracket junk port not linked"
    (not (linked "https://[::1]junk:80/x"));
  check "bracket double port not linked"
    (not (linked "https://[::1]:80:80/x"));
  check "bracket junk not shortened"
    (not (shortened "https://[::1]junk:80/alpha/beta/gamma"))
