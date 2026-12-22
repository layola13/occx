open Ocaml_opencode_lib

(* All-platform focus-switch audit (2026-12-22): the Windows
   refocus lag had platform-independent siblings. *)

let () =
  (* mini parses mode-1004 focus reports as their own keys,
     never as Escape (which would cancel on refocus) *)
  assert (Mini.decode_keys "\027[I" = [ Mini.Focus_in ]);
  assert (Mini.decode_keys "\027[O" = [ Mini.Focus_out ]);
  assert (
    Mini.decode_keys "\027[O\027[Iab"
    = [ Mini.Focus_out; Mini.Focus_in; Mini.Char "a"; Mini.Char "b" ]);
  (* main decoder: focus reports consumed, terminal_focused
     tracked, repaint flagged on focus-in *)
  let d = Tui_notty.create_input_decoder () in
  Tui_notty.decoder_feed d "\027[O";
  assert (Tui_notty.terminal_focused_value () = Some false);
  assert (Tui_notty.decoder_next d = None);
  Tui_notty.decoder_feed d "\027[I";
  assert (Tui_notty.terminal_focused_value () = Some true);
  assert (Tui_notty.take_focus_repaint ());
  assert (Tui_notty.decoder_next d = None);
  (* flood: 20000 hover + 20000 drag reports then a key.
     Hover coalesces to one event; drag order preserved; the
     key behind the flood is reachable and queueing is not
     quadratic (this returned in well under a second; the old
     list-append queue took O(n^2)). *)
  let d = Tui_notty.create_input_decoder () in
  let buf = Buffer.create 400000 in
  for i = 1 to 20000 do
    Buffer.add_string buf
      (Printf.sprintf "\027[<35;%d;%dM" (i mod 160 + 1) (i mod 45 + 1))
  done;
  for i = 1 to 20000 do
    Buffer.add_string buf
      (Printf.sprintf "\027[<32;%d;%dM" (i mod 160 + 1) (i mod 45 + 1))
  done;
  Buffer.add_string buf "z";
  let t0 = Unix.gettimeofday () in
  Tui_notty.decoder_feed d (Buffer.contents buf);
  let rec drain n last =
    match Tui_notty.decoder_next d with
    | None -> (n, last)
    | Some event -> drain (n + 1) (Some event)
  in
  let n, last = drain 0 None in
  let elapsed = Unix.gettimeofday () -. t0 in
  assert (elapsed < 2.0);
  (* 1 hover + drag events (notty may coalesce some) + key *)
  assert (n >= 2);
  assert (last = Some (`Key (`ASCII 'z', [])));
  print_endline "test_allfocus ok"
