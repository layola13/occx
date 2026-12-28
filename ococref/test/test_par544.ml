(* par544: transcript rescan vs opencode v2.6.6 (source read as
   text only, never compiled or run: TS TUI ui/link.tsx,
   routes/session/{index,message-parts,group-view,
   activity-summary,dialog-execute,find-view}.tsx/ts and the
   markdown rendering behind them).

   Gap fixed: ui/link.tsx urlRanges drops a regex match whole
   when URL.canParse rejects it.  The click-side replica
   (Tui_notty.url_ranges, the notty stand-in for opentui's
   per-cell link marks) only required a non-empty host after
   the scheme, so a click on transcript text like
   https://a:99999/x, https://#frag or https://999.1.1.1/
   resolved a link the original never marks -- and the painted
   user-prompt link (tui_message user_text_rendered) already
   dropped exactly those hrefs, so paint and click disagreed.
   urlRanges now gates on the same WHATWG parse_http_url the
   painted link uses; the parser moved to Tui_util (tui_notty
   cannot reference tui_message: tui_screens -> tui_pixel ->
   tui_notty closes the cycle), with tui_message keeping an
   alias so the execute-summary shortening is unchanged.

   Rescanned without a further provable gap: markdown block /
   inline edges (code spans, entities, hard breaks, reference
   labels, fences, tables, setext vs hr, autolinks, footnotes),
   locale / collapse-tool-output, activity summary, find,
   reasoning summary, diff rows, media strip tiles, and tool
   rows.  A few of those edges are pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par544: " ^ name)

let hrefs text =
  List.map (fun (_, _, href) -> href) (Tui_notty.url_ranges text)

(* --- urlRanges URL.canParse gate: rejected hrefs drop whole --- *)

let () =
  let dropped name text = check name (hrefs text = []) in
  dropped "port above 65535" "see https://a:99999/x end";
  dropped "non-numeric port" "see https://a:80x/x end";
  dropped "bare ipv6 colons" "see https://a:b:c/x end";
  dropped "empty host fragment" "see https://#frag end";
  dropped "empty host query" "see https://?q end";
  dropped "empty host after userinfo" "see https://@/ end";
  dropped "empty hostname with port" "see https://:8080/x end";
  dropped "unclosed bracket host" "see https://[::1 end";
  dropped "non-ipv6 bracket host" "see https://[foo]/x end";
  dropped "forbidden host bar" "see https://a|b/x end";
  dropped "forbidden host caret" "see https://a^b/x end";
  dropped "ipv4 overflow host" "see https://999.1.1.1/x end";
  dropped "domain ends in number" "see https://example.123/x end";
  dropped "bad percent host" "see https://example%zz.com/x end";
  (* scanning resumes after the raw match, never inside it: an
     inner valid URL inside a dropped match stays dropped, the
     next separate URL still resolves *)
  check "dropped match not rescanned"
    (hrefs "https://a:99999/https://example.com/" = []);
  check "next url after dropped"
    (hrefs "https://a:99999/x https://example.com/"
     = [ "https://example.com/" ]);
  check "click on rejected resolves nothing"
    (Tui_notty.link_at_lines [ "see https://a:99999/x" ] ~x:6 ~y:0
     = None)

(* --- urlRanges: parseable hrefs keep resolving --- *)

let () =
  check "plain"
    (hrefs "see https://example.com/a end"
     = [ "https://example.com/a" ]);
  check "trailing sentence dot strips"
    (hrefs "see https://example.com/path. end"
     = [ "https://example.com/path" ]);
  check "trailing parens strip"
    (hrefs "(https://example.com/a_(b))"
     = [ "https://example.com/a_(b" ]);
  check "userinfo and port"
    (hrefs "https://user:pass@example.com:8080/x"
     = [ "https://user:pass@example.com:8080/x" ]);
  check "ipv6 with port"
    (hrefs "https://[::1]:8080/x" = [ "https://[::1]:8080/x" ]);
  check "ipv4 with port"
    (hrefs "http://127.0.0.1:3000/" = [ "http://127.0.0.1:3000/" ]);
  check "domain trailing dot"
    (hrefs "https://example.com./x" = [ "https://example.com./x" ]);
  check "backslash path parses"
    (hrefs "https://example.com\\path"
     = [ "https://example.com\\path" ]);
  check "empty port parses"
    (hrefs "https://example.com:/x" = [ "https://example.com:/x" ]);
  check "click on valid resolves"
    (Tui_notty.link_at_lines [ "see https://example.com/a" ] ~x:6
       ~y:0
     = Some "https://example.com/a")

(* --- parse_http_url alias: execute-summary side unchanged --- *)

let () =
  check "alias rejects bad port"
    (Tui_message.parse_http_url "https://a:99999/x" = None);
  check "alias accepts plain"
    (Tui_message.parse_http_url "https://example.com/x" <> None);
  check "util and alias agree"
    (Tui_util.parse_http_url "https://999.1.1.1/x"
     = Tui_message.parse_http_url "https://999.1.1.1/x")

(* --- markdown edges probed, pinned --- *)

let md text =
  String.concat "\n"
    (Tui_message.markdown_lines ~color:false ~width:80 text)

let () =
  check "entities"
    (md "&#0; &copy &copy; &MadeUpEntity; &#35;"
     = "\u{fffd} &copy \u{a9} &MadeUpEntity; #");
  check "hard break backslash" (md "a\\\nb" = "a\nb");
  check "para ordered 2 does not interrupt"
    (md "para\n2. item" = "para 2. item");
  check "para ordered 1 interrupts"
    (md "para\n1. item" = "para\n1. item");
  check "fence info backtick is paragraph"
    (md "``` a`b\nx\n```" = "``` a`b x");
  check "table column mismatch is paragraph"
    (md "| a | b |\n|---|\n| 1 | 2 |"
     = "| a | b | |---| | 1 | 2 |");
  check "single tilde strike" (md "~a~ ~~b~~" = "a b");
  check "collapsed reference conceals"
    (md "[a][]\n\n[a]: /url" = "a\n\n[a]: /url");
  check "footnote conceals brackets"
    (md "a[^1]\n\n[^1]: note" = "a^1\n\n[^1]: note");
  check "image in link" (md "[![alt](img.png)](/url)" = "alt (/url)")

let () = print_endline "par544 ok"
