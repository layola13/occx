(* par542: composer/home rescan vs opencode v2.6.6 (original
   read as text only, never compiled or run: TS routes/home.tsx,
   component/prompt/{index,autocomplete,draft-stash},
   prompt/{parse,display,content,part,mention,history,stash,
   attachment,codec,restore,traits,reference-completion,
   directory-completion,directory-recents,frecency}).

   Gap fixed: prompt/part.ts expandTrackedPastedText does not
   skip a stale pasted range.  Ranges expand right to left over
   the result, but each slice index is promptOffsetIndex(text,
   offset) -- the last grapheme boundary at most the offset in
   the original text -- so a range past the text clamps to its
   end and the part appends, a negative range prepends, an
   inverted range duplicates the span between its ends, and an
   offset inside a grapheme snaps to the boundary before it;
   JS slice then clamps an index past the shrunk result.  The
   port skipped any range with stop past the (mutating) result
   or a negative start, and crashed (String.sub) on an inverted
   range whose start lay past the text.  Reachable: history /
   stash entries keep pasted offsets as written
   (parsePromptInfo checks only text/pasted), so a recalled
   entry can carry them into submit, the editor, and clipboard
   copy (getClipboardText's tracked branch). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par542: " ^ name)

let pasted text start stop : Tui_input.pasted =
  { text; label = "[Pasted ~3 lines]"; start; stop }

let expanded text parts =
  Tui_input.expanded_text { (Tui_input.of_text text) with pasted = parts }

let () =
  (* reachable: a history entry keeps the stale offsets as
     written, and recalling it expands on submit *)
  let json =
    match
      Json.parse
        {|{"text":"abc","pasted":[{"text":"XYZ","source":{"start":10,"end":12,"text":"[Pasted ~3 lines]"}}]}|}
    with
    | Ok json -> json
    | Error _ -> failwith "par542: fixture parse"
  in
  let loaded =
    match Prompt_attach.entry_of_json json with
    | Some entry -> entry
    | None -> failwith "par542: entry_of_json"
  in
  check "stale pasted offsets load as written"
    (match loaded.pasted with
     | [ p ] -> p.start = 10 && p.stop = 12
     | _ -> false);
  let recalled =
    Tui_input.apply_history_entry (Tui_input.of_text "") loaded true
  in
  check "range past the text appends its part"
    (Tui_input.expanded_text recalled = "abcXYZ");
  (match Tui_input.submit recalled with
   | _, Tui_input.Submit { text; _ } ->
       check "submit sends the appended expansion" (text = "abcXYZ")
   | _ -> failwith "par542: submit action");

  (* negative range: both indexes clamp to 0, the part prepends *)
  check "negative range prepends"
    (expanded "abc" [ pasted "XYZ" (-5) (-1) ] = "XYZabc");
  (* inverted range duplicates the span between its ends *)
  check "inverted range duplicates"
    (expanded "abcde" [ pasted "X" 4 2 ] = "abcdXcde");
  (* inverted range starting past the text used to crash *)
  check "inverted range past the text clamps its start"
    (expanded "abcde" [ pasted "X" 99 2 ] = "abcdeXcde");
  (* empty range at the end appends; at 0 prepends *)
  check "empty range at end appends"
    (expanded "abc" [ pasted "X" 3 3 ] = "abcX");
  check "empty range at start prepends"
    (expanded "abc" [ pasted "X" 0 0 ] = "Xabc");

  (* offsets inside a grapheme snap to the boundary before it:
     "e" + U+0301 is one cluster (bytes 0..3), then "x" *)
  let cluster = "e\xcc\x81x" in
  check "mid-grapheme range snaps to cluster start"
    (expanded cluster [ pasted "X" 1 3 ] = "Xx");
  check "range covering the cluster replaces it whole"
    (expanded cluster [ pasted "X" 0 3 ] = "Xx");
  check "stale range after a cluster appends after it"
    (expanded cluster [ pasted "X" 99 99 ] = cluster ^ "X");

  (* equal starts keep list order (JS sort is stable): the
     wider part expands first, the narrower then slices the
     result at the original indexes *)
  check "equal starts expand in list order"
    (expanded "abcd" [ pasted "XX" 1 3; pasted "Y" 1 2 ] = "aYXd");
  (* a right-hand expansion that shrinks the result leaves the
     left range's stop past the new end; JS slice clamps it *)
  check "shrunk result clamps the next slice"
    (expanded "abcdefgh" [ pasted "Z" 0 8; pasted "" 6 8 ] = "Z");
  (* ordinary chips still expand in place, right to left *)
  check "ordinary chips expand"
    (expanded "a[P1]b[P2]c" [ pasted "one" 1 5; pasted "two" 6 10 ]
     = "aonebtwoc");

  (* getClipboardText tracked branch: only chips fully inside
     the selection expand, at offsets relative to it, with the
     same clamping *)
  let selected text parts =
    Tui_input.selected_text_expanded
      {
        (Tui_input.of_text text) with
        anchor = Some 0;
        cursor = String.length text;
        pasted = parts;
      }
  in
  check "selection expands an ordinary chip"
    (selected "a[P1]b" [ pasted "one" 1 5 ] = "aoneb");
  check "selection inverted stale chip clamps, not crashes"
    (selected "abcde" [ pasted "X" 99 2 ] = "abcdeXcde");
  check "selection mid-grapheme chip snaps"
    (selected cluster [ pasted "X" 1 3 ] = "Xx");
  check "selection partly covering a chip copies it as written"
    (selected "a[P1]b" [ pasted "one" 1 99 ] = "a[P1]b");
  check "no selection copies nothing"
    (Tui_input.selected_text_expanded
       { (Tui_input.of_text "abc") with pasted = [ pasted "X" 0 3 ] }
     = "");

  print_endline "par542 ok"
