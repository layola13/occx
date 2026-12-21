(* par227: TUI Find收尾 -- Unicode case folding and rendering
   decorations in shown-text matching. Original:
   routes/session/find.ts findPattern (per-code-point lowercase,
   a character whose lowercase form is longer stays as typed)
   + giu regex (Unicode simple case folding), find-view.tsx
   useFindHighlight shown count over what markdown renders
   (list bullets and the visible "label (url)" link target are
   shown text). *)

open Ocaml_opencode_lib

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let strip_ansi text =
  let buffer = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if text.[i] = '\027' then
        let rec skip j =
          if j < String.length text
             && not (text.[j] >= '@' && text.[j] <= '~')
          then skip (j + 1)
          else j + 1
        in
        go (skip (i + 2))
      else begin
        Buffer.add_char buffer text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buffer

let count text query = Tui_find.count_in text (Tui_find.pattern query)

let shown text query =
  Tui_message.find_shown_count text (Tui_find.pattern query)

let model : Message.model_ref =
  { providerID = "anthropic"; id = "claude-opus-4-1"; variant = None }

let assistant id text =
  Message.assistant ~id ~agent:"build" ~model
    [ Message.Text { text; native = None } ]

let () =
  (* --- Unicode case folding (giu) --- *)
  assert (count "\u{00c9}mile \u{00e9}mile" "\u{00c9}MILE" = 2);
  (* Greek sigma: capital, small and final all fold to σ *)
  assert (count "\u{03a3} \u{03c3} \u{03c2}" "\u{03a3}" = 3);
  assert (count "\u{03a3} \u{03c3} \u{03c2}" "\u{03c2}" = 3);
  (* dotted capital I: no simple folding, matches only itself,
     never the i + combining dot expansion *)
  assert (count "Tell me about \u{0130}stanbul" "\u{0130}stanbul" = 1);
  assert (count "Tell me about \u{0130}stanbul" "\u{0130}STANBUL" = 1);
  assert (count "i\u{0307}stanbul" "\u{0130}stanbul" = 0);
  assert (count "\u{0130}stanbul" "i\u{0307}" = 0);
  (* sharp s: ß and ẞ fold together, neither matches "ss" *)
  assert (count "\u{00df} \u{1e9e} ss" "\u{00df}" = 2);
  assert (count "\u{00df} \u{1e9e}" "ss" = 0);
  (* long s, micro sign, Kelvin sign fold to s / μ / k *)
  assert (count "\u{017f} s S" "\u{017f}" = 3);
  assert (count "\u{00b5} \u{03bc} \u{039c}" "\u{00b5}" = 3);
  assert (count "\u{212a} k K" "k" = 3);
  (* Cherokee small letters fold to the capital forms *)
  assert (count "\u{13a0} \u{ab70}" "\u{13a0}" = 2);
  (* astral plane: Deseret capital/small *)
  assert (count "\u{10400} \u{10428}" "\u{10428}" = 2);
  (* titlecase digraphs fold with upper and lower *)
  assert (count "\u{01c4} \u{01c5} \u{01c6}" "\u{01c6}" = 3);
  assert (count "\u{01c7} \u{01c8} \u{01c9}" "\u{01c9}" = 3);
  (* Greek with prosgegrammeni: simple folding 1F88 -> 1F80 *)
  assert (count "\u{1f88} \u{1f80}" "\u{1f88}" = 2);
  (* ligature ﬀ has no simple folding: itself only, not "ff" *)
  assert (count "\u{fb00} ff" "\u{fb00}" = 1);
  assert (count "\u{fb00} ff" "ff" = 1);
  (* Cyrillic and fullwidth *)
  assert (count "\u{041c}\u{043e}\u{0441}\u{043a}\u{0432}\u{0430}"
            "\u{043c}\u{043e}\u{0441}\u{043a}\u{0432}\u{0430}"
          = 1);
  assert (count "\u{ff2e}\u{ff25}\u{ff25}\u{ff24}\u{ff2c}\u{ff25}"
            "\u{ff4e}\u{ff45}\u{ff45}\u{ff44}\u{ff4c}\u{ff45}"
          = 1);
  (* non-overlapping, byte offsets past multibyte text *)
  assert (
    Tui_find.ranges "\u{00e9} needle needle" (Tui_find.pattern "needle")
    = [ (3, 9); (10, 16) ]);
  assert (
    Tui_find.ranges "\u{10400}x" (Tui_find.pattern "X") = [ (4, 5) ]);
  assert (count "aaaa" "aa" = 2);
  assert (count "a.b axb" "a.b" = 1);

  (* --- pattern identity: per-code-point lowercase --- *)
  assert (Tui_find.pattern "\u{0130}Stanbul"
          = Tui_find.pattern "\u{0130}stanbul");
  assert (Tui_find.pattern "Needle" = Tui_find.pattern "needle");
  assert (Tui_find.pattern "\u{13a0}" = Tui_find.pattern "\u{ab70}");
  (* Σ lowercases to σ, ς stays ς: different patterns, same
     matches -- a case-only edit between them is a new query *)
  assert (Tui_find.pattern "\u{03a3}" <> Tui_find.pattern "\u{03c2}");
  assert (Tui_find.pattern "\u{00b5}" <> Tui_find.pattern "\u{03bc}");
  (* JS trim: ideographic space and NBSP around the query *)
  assert (Tui_find.pattern "\u{3000}needle\u{00a0}"
          = Tui_find.pattern "needle");
  assert (Tui_find.pattern "\u{3000}\u{00a0}" = None);

  (* --- shown text: list bullets count --- *)
  assert (shown "- alpha\n- beta" "-" = Some 2);
  assert (shown "- alpha\n- beta" "- alpha" = Some 1);
  assert (shown "* alpha\n+ beta" "alpha" = Some 1);
  assert (shown "1. first\n2. second" "1." = Some 1);
  assert (shown "1. first\n2. second" "2. second" = Some 1);
  assert (shown "- [ ] todo\n- [x] done" "[ ]" = Some 1);
  assert (shown "- [ ] todo\n- [x] done" "[x] done" = Some 1);
  (* nested bullet keeps its marker *)
  assert (shown "- outer\n  - inner" "-" = Some 2);

  (* --- shown text: visible link target counts --- *)
  assert (shown "[label](https://example.com/needle)" "needle" = Some 1);
  assert (shown "[label](https://example.com/needle)" "(https" = Some 1);
  assert (
    shown "[label](https://example.com/needle)"
      "label (https://example.com/needle)"
    = Some 1);
  (* label and target are separate occurrences in shown order *)
  assert (shown "[needle](https://e.x/needle) and needle" "needle" = Some 3);
  (* concealed markup still does not count *)
  assert (shown "```needle\ncode\n```" "needle" = Some 0);
  assert (shown "**nee**dle" "needle" = Some 1);
  assert (shown "![needle](i.png)" "i.png" = Some 0);

  (* --- matches over history use the shown count --- *)
  let history =
    [
      Message.user ~id:"msg_u" "\u{00c9}mile in prompt";
      assistant "msg_a"
        "- \u{00e9}mile item\n\n[docs](https://e.x/\u{00e9}mile)";
    ]
  in
  let shown_of query (part : Tui_find.part) =
    if not part.markdown then None
    else Tui_message.find_shown_count part.text (Tui_find.pattern query)
  in
  let matches =
    Tui_find.matches ~shown:(shown_of "\u{00c9}MILE") history
      "\u{00c9}MILE"
  in
  assert (List.length matches = 3);
  assert (Tui_find.counts matches = [ ("msg_u", 1); ("msg_a", 2) ]);
  (* the bullet itself is a match in the assistant part *)
  let bullet_matches =
    Tui_find.matches ~shown:(shown_of "-") history "-"
  in
  assert (Tui_find.counts bullet_matches = [ ("msg_a", 1) ]);

  (* --- paint: decorations paint, occurrence order = shown --- *)
  let paint query current text =
    let find =
      {
        Tui_message.fv_query = query;
        fv_current = Some ("msg_p", "text:0", current);
        fv_found = None;
        fv_counts = [];
      }
    in
    Tui_message.message_lines ~color:true ~width:80
      ~verbosity:Tui_message.Medium ~find (assistant "msg_p" text)
    |> String.concat "\n"
  in
  (* link target is occurrence 1, between label and plain *)
  let link_text = "[needle](https://e.x/needle) and needle" in
  let current0 = paint "needle" 0 link_text in
  let current1 = paint "needle" 1 link_text in
  let current2 = paint "needle" 2 link_text in
  assert (contains (strip_ansi current1) "needle (https://e.x/needle)");
  assert (current0 <> current1 && current1 <> current2);
  assert (strip_ansi current0 = strip_ansi current1);
  (* list bullets paint as their own occurrences *)
  let list_text = "- alpha\n- beta" in
  let bullet0 = paint "-" 0 list_text in
  let bullet1 = paint "-" 1 list_text in
  assert (contains (strip_ansi bullet1) "- alpha");
  assert (contains (strip_ansi bullet1) "- beta");
  assert (bullet0 <> bullet1);
  (* Unicode match paints in the rendered line *)
  let uni = paint "\u{00c9}MILE" 0 "caf\u{00e9} \u{00c9}mile" in
  assert (contains (strip_ansi uni) "\u{00c9}mile");
  assert (strip_ansi uni <> uni);
  print_endline "par227 ok"
