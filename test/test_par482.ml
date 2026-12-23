(* par482: composer/home scan vs opencode v2.6.6
   (cli-rs prompt/paste.rs clipboard_text, read as text only).

   A mouse copy whose text is exactly the composer editor
   selection expands the pastes that selection holds by offset,
   so a repeated label maps to its own paste: selecting only
   the second "[Pasted ~3 lines]" copies the second paste, a
   hand-typed label inside the selection stays verbatim, and a
   chip the selection only partly covers is not expanded.
   Copies that are not the editor selection keep the
   placeholder search (labels matched in composer order). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par482: " ^ name)

let () =
  let root = Filename.get_temp_dir_name () in
  let session =
    Session.create_new ~projectID:"par482"
      ~location:{ Session.directory = root; workspaceID = None }
      ()
  in
  let tui =
    Tui.create ~agent:"build" ~model:"some-model" ~provider:"opencode"
      ~directory:root ~color_enabled:false session
  in
  let base = Tui_app.create ~width:80 ~height:24 tui in
  let label = "[Pasted ~3 lines]" in
  (* label is 17 chars: chips at 0-17 and 22-39 *)
  let with_input text pasted anchor cursor =
    {
      base with
      Tui_app.input =
        {
          base.Tui_app.input with
          Tui_input.text;
          pasted;
          anchor;
          cursor;
        };
    }
  in
  let chip text start =
    { Tui_input.text; label; start; stop = start + String.length label }
  in
  let dup_text = label ^ " and " ^ label in
  let dup_pasted = [ chip "SECOND" 22; chip "FIRST" 0 ] in
  (* only the second duplicate selected: its own paste *)
  let state = with_input dup_text dup_pasted (Some 22) 39 in
  check "second duplicate maps to second paste"
    (Tui_app.clipboard_text state label = "SECOND");
  let state = with_input dup_text dup_pasted (Some 39) 22 in
  check "reversed second duplicate maps to second paste"
    (Tui_app.clipboard_text state label = "SECOND");
  let state = with_input dup_text dup_pasted (Some 18) 39 in
  check "selection ending at second duplicate"
    (Tui_app.clipboard_text state ("and " ^ label) = "and SECOND");
  let state = with_input dup_text dup_pasted (Some 0) 39 in
  check "both duplicates expand by offset"
    (Tui_app.clipboard_text state dup_text = "FIRST and SECOND");
  (* first chip only partly covered, second fully: only second *)
  let state = with_input dup_text dup_pasted (Some 13) 39 in
  check "partly covered chip stays, covered duplicate expands"
    (Tui_app.clipboard_text state ("nes] and " ^ label)
     = "nes] and SECOND");
  (* hand-typed label selected, chip elsewhere: verbatim *)
  let state =
    with_input (label ^ " " ^ label) [ chip "REAL" 18 ] (Some 0) 17
  in
  check "typed label inside selection stays verbatim"
    (Tui_app.clipboard_text state label = label);
  (* empty-label chip inside the selection inserts at its offset *)
  let state =
    with_input "ab"
      [ { Tui_input.text = "X"; label = ""; start = 1; stop = 1 } ]
      (Some 0) 2
  in
  check "empty-label chip inserts at its offset"
    (Tui_app.clipboard_text state "ab" = "aXb");
  (* not the editor selection: placeholder search in order *)
  let state = with_input dup_text dup_pasted None 39 in
  check "no editor selection keeps placeholder search"
    (Tui_app.clipboard_text state label = "FIRST");
  let state = with_input dup_text dup_pasted (Some 22) 39 in
  check "copy differing from editor selection keeps placeholder search"
    (Tui_app.clipboard_text state ("and " ^ label) = "and FIRST");
  (* focus guard from par478 still wins over the offset path *)
  check "dialog copy of editor selection stays verbatim"
    (Tui_app.clipboard_text (Tui_app.open_dialog state Tui_app.Models)
       label
     = label);
  print_endline "par482 ok"
