(* par486: composer/home scan vs opencode v2.6.6
   (cli-rs local/src/jsonl.rs parse_history, read as text only).

   Prompt history load keeps at most 50 valid entries within
   16 MiB of line bytes, parsed from the end: the newest valid
   entry always stays even past the budget, the first older
   entry that would push cumulative line bytes past 16 MiB ends
   the scan (older smaller entries do not come back), and
   invalid lines count for neither limit. ococ kept the newest
   50 regardless of size. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par486: " ^ name)

let budget = 16 lsl 20

(* A valid history line of exactly [len] bytes whose text starts
   with [marker]. *)
let line_of_len len marker =
  let empty = {|{"text":"","pasted":[]}|} in
  let fill = len - String.length empty - String.length marker in
  Printf.sprintf {|{"text":"%s%s","pasted":[]}|} marker
    (String.make fill 'x')

let texts entries =
  List.map (fun (e : Tui_input.history_entry) -> String.sub e.text 0 1) entries

let () =
  (* newest entry past the budget stays; older small one goes *)
  let huge = line_of_len (budget + 1) "H" in
  let small = line_of_len 64 "S" in
  let entries = Prompt_attach.parse_history (small ^ "\n" ^ huge ^ "\n") in
  check "newest over budget kept alone" (texts entries = [ "H" ]);
  (* cumulative exactly at the budget: both kept *)
  let half = budget / 2 in
  let a = line_of_len half "A" and b = line_of_len half "B" in
  let entries = Prompt_attach.parse_history (a ^ "\n" ^ b ^ "\n") in
  check "cumulative at budget kept" (texts entries = [ "A"; "B" ]);
  (* one byte over: the crossing entry ends the scan, an older
     small entry is not revived *)
  let a = line_of_len (half + 1) "A" in
  let entries =
    Prompt_attach.parse_history (small ^ "\n" ^ a ^ "\n" ^ b ^ "\n")
  in
  check "crossing entry ends scan" (texts entries = [ "B" ]);
  (* invalid lines count for neither limit: a huge invalid line
     between two valid ones does not eat the budget *)
  let invalid = String.make (budget + 1) '!' in
  let entries =
    Prompt_attach.parse_history (small ^ "\n" ^ invalid ^ "\n" ^ small ^ "\n")
  in
  check "invalid line not counted" (texts entries = [ "S"; "S" ]);
  (* the 50-entry cap still applies, newest kept in order *)
  let lines =
    List.init 60 (fun i ->
        Printf.sprintf {|{"text":"%c","pasted":[]}|}
          (Char.chr (Char.code 'a' + (i mod 26))))
  in
  let entries =
    Prompt_attach.parse_history (String.concat "\n" lines ^ "\n")
  in
  check "50 cap" (List.length entries = 50);
  check "50 cap keeps newest"
    ((List.nth entries 49).Tui_input.text = "h"
    && (List.hd entries).Tui_input.text = "k");
  print_endline "par486 ok"
