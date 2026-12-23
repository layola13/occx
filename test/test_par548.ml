(* par548: transcript/tool rescan vs opencode v2.6.6 (source read
   as text only, never compiled or run: TS TUI
   routes/session/{index,message-parts,group-view,
   activity-summary,dialog-execute,dialog-message,
   dialog-timeline,find,rows,anchors,gallery,mount-budget}.tsx/ts,
   grouping/{session,tree}.ts, component/media/{model,strip}.ts,
   component/dialog-shell-output.tsx, context/thinking.ts, and
   util/{tool-display,collapse-tool-output,locale,todo,diff,
   marquee}.ts).

   Gap fixed: component/media/model.ts mentionedVideos opens a
   quoted span only where the quote is not flanked by a letter,
   number or underscore -- the SPAN regex guards are
   (?<![\p{L}\p{N}_]) and (?![\p{L}\p{N}_]).  The replica's
   is_letter_digit approximated \p{L}/\p{N} outside ASCII as
   "almost everything from U+00AA up", so a symbol, emoji,
   combining mark, box-drawing char, private-use or unassigned
   code point flanking the quote counted as a letter and the
   span never opened: a reply like [clapper]"my clip.mp4" named
   only the word clip.mp4, never the spaced file the original
   collects (and then existence-checks for the transcript media
   strip).  Unicode_norm.is_letter_or_number now carries the
   real general-category L*/N* ranges and the span guards use
   it.

   The other edges probed are pinned below: letter/number
   flanks of every L/N subcategory still block the span, and
   the mention forms rescanned around it (backtick spans, link
   targets, words, globs, schemes) keep their shape. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par548: " ^ name)

let mentioned text =
  Tui_screens.media_mentioned_videos ~directory:"/work" text
  |> List.map fst

(* A spaced quoted span names the spaced file first, then its
   words (mentions(): the span, then the span's words). *)
let spaced = [ "/work/my clip.mp4"; "/work/clip.mp4" ]
let word_only = [ "/work/clip.mp4" ]

(* --- non-letter/number flanks open the quoted span --- *)

let () =
  check "emoji before double quote"
    (mentioned "\u{1f3ac}\"my clip.mp4\"" = spaced);
  check "emoji after double quote"
    (mentioned "\"my clip.mp4\"\u{1f3ac}" = spaced);
  check "arrow before single quote"
    (mentioned "\u{2192}'my clip.mp4'" = spaced);
  check "combining mark before quote"
    (mentioned "e\u{301}\"my clip.mp4\"" = spaced);
  check "box drawing before quote"
    (mentioned "\u{2500}\"my clip.mp4\"" = spaced);
  check "copyright sign before quote"
    (mentioned "\u{a9}\"my clip.mp4\"" = spaced);
  check "degree sign after quote"
    (mentioned "\"my clip.mp4\"\u{b0}" = spaced);
  check "private use before quote"
    (mentioned "\u{e000}\"my clip.mp4\"" = spaced);
  check "unassigned before quote"
    (mentioned "\u{378}\"my clip.mp4\"" = spaced);
  check "currency sign before quote"
    (mentioned "\u{20ac}\"my clip.mp4\"" = spaced);
  check "math symbol before quote"
    (mentioned "\u{2211}\"my clip.mp4\"" = spaced);
  check "modifier symbol before quote"
    (mentioned "\u{5e}\"my clip.mp4\"" = spaced)

(* --- letter/number/underscore flanks still block it --- *)

let () =
  check "ascii letter before quote"
    (mentioned "x\"my clip.mp4\"" = word_only);
  check "ascii letter after quote"
    (mentioned "\"my clip.mp4\"x" = word_only);
  check "digit before quote" (mentioned "9\"my clip.mp4\"" = word_only);
  check "underscore before quote"
    (mentioned "_\"my clip.mp4\"" = word_only);
  check "cjk letter before quote"
    (mentioned "\u{3042}\"my clip.mp4\"" = word_only);
  check "arabic-indic digit before quote"
    (mentioned "\u{663}\"my clip.mp4\"" = word_only);
  check "superscript two before quote"
    (mentioned "\u{b2}\"my clip.mp4\"" = word_only);
  check "roman numeral before quote"
    (mentioned "\u{216b}\"my clip.mp4\"" = word_only);
  check "modifier letter before quote"
    (mentioned "\u{2b0}\"my clip.mp4\"" = word_only);
  check "fraction before quote"
    (mentioned "\u{bd}\"my clip.mp4\"" = word_only);
  check "apostrophe inside word opens no span"
    (mentioned "it's 'my clip.mp4'" = spaced)

(* --- the category table itself --- *)

let () =
  let ln = Unicode_norm.is_letter_or_number in
  check "ln ascii" (ln 0x61 && ln 0x5a && ln 0x39 && not (ln 0x5f));
  check "ln latin-1" (ln 0xaa && ln 0xb5 && ln 0xba && ln 0xb2 && ln 0xbc);
  check "ln not symbols"
    (not (ln 0xa9) && not (ln 0xb0) && not (ln 0xd7) && not (ln 0xf7));
  check "ln marks and format" (not (ln 0x301) && not (ln 0x200d));
  check "ln astral letter" (ln 0x10400 && ln 0x1d7ce);
  check "ln astral symbol" (not (ln 0x1f3ac));
  check "ln unassigned and private use"
    (not (ln 0x378) && not (ln 0xe000) && not (ln 0x10ffff))

(* --- mention forms around the span, rescanned --- *)

let () =
  check "backtick span" (mentioned "`my clip.mp4`" = spaced);
  check "link angle target" (mentioned "[x](<my clip.mp4>)" = [ "/work/my clip.mp4" ]);
  check "plain word" (mentioned "see clip.mp4." = word_only);
  check "glob names nothing" (mentioned "*.mp4" = []);
  check "scheme names nothing" (mentioned "https://x/clip.mp4" = []);
  check "emphasis word" (mentioned "**clip.mp4**" = word_only);
  check "flag value" (mentioned "--output=clip.mp4" = word_only)
