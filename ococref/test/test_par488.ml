(* par488: transcript/markdown/tool/footer rescan vs opencode
   v2.6.6 (TS TUI routes/session/message-parts.tsx <markdown
   conceal> over the CommonMark/GFM engine OpenTUI ships;
   original read as text only, never compiled or run).

   Gap fixed: an ordered list whose first marker carries
   leading zeros ("01. item", "001) item") still starts at
   number 1, so it interrupts a paragraph like "1. item"
   (CommonMark list-interruption rule: an ordered list may
   interrupt a paragraph only when it starts with 1, and the
   start number is the marker's numeric value, leading zeros
   included in the 1-9 digit marker).  The port compared the
   marker label literally against "1."/"1)", so "para\n01.
   item" folded the item into the paragraph text instead of
   opening the list.  is_para_continuation now reads the
   marker's numeric value; a non-1 start ("02.", "10.") and
   an empty item of any number still continue the paragraph. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par488: " ^ name)

let md text =
  Tui_message.markdown_lines ~color:false ~width:80 text
  |> String.concat "\n"

let () =
  (* start number 1 with leading zeros interrupts *)
  check "01. interrupts" (md "para\n01. item" = "para\n01. item");
  check "001) interrupts" (md "para\n001) item" = "para\n001) item");
  check "000000001. interrupts"
    (md "para\n000000001. item" = "para\n000000001. item");
  (* the plain forms keep interrupting *)
  check "1. interrupts" (md "para\n1. item" = "para\n1. item");
  check "1) interrupts" (md "para\n1) item" = "para\n1) item");
  (* a non-1 start still folds into the paragraph *)
  check "02. continues" (md "para\n02. item" = "para 02. item");
  check "2. continues" (md "para\n2. item" = "para 2. item");
  check "10. continues" (md "para\n10. item" = "para 10. item");
  check "0. continues" (md "para\n0. item" = "para 0. item");
  check "00. continues" (md "para\n00. item" = "para 00. item");
  (* an empty item never interrupts, whatever its number *)
  check "01. empty continues" (md "para\n01." = "para 01.");
  check "1. empty continues" (md "para\n1." = "para 1.");
  (* after a blank line the list opens regardless *)
  check "02. after blank" (md "para\n\n02. item" = "para\n\n02. item");
  (* inside a blockquote the same interruption rule applies *)
  check "quote 01. interrupts"
    (md "> para\n> 01. item" = "│ para\n│ 01. item");
  check "quote 02. continues"
    (md "> para\n> 02. item" = "│ para 02. item");
  print_endline "par488 ok"
