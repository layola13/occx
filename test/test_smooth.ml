open Ocaml_opencode_lib

(* Frame-cost regression: steady/typing/resize/streaming frames
   over a long session must stay inside the 60fps budget with
   bounded allocation. The alloc bounds are the point: at
   60fps, MB/frame churn is GC stutter on low-spec machines
   (the pre-fix frame allocated ~1.5MB, streaming ~0.5MB). *)

let check name cond =
  if not cond then failwith ("test_smooth: " ^ name)

let model =
  { Message.id = "test-model"; providerID = "test"; variant = None }

let long_state n =
  let session = Session.create_new ~title:"Smooth" () in
  for i = 1 to n do
    Session.add_user session
      (Printf.sprintf "question %d about the streaming renderer" i);
    ignore
      (Session.add_message session
         (Message.assistant_text ~agent:"build" ~model
            (Printf.sprintf
               "## Reply %d\n\n- **CLI**: streaming output with \
                `inline code` and **bold** text wrapping across \
                the terminal width for measurement purposes.\n\
                - **Core**: config discovery, JSONC, session \
                persistence and migration details here.\n\n\
                A plain paragraph that wraps over several lines \
                when rendered at a normal terminal width, with \
                enough words to exercise markdown and wrapping.\n"
               i)))
  done;
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" session
  in
  Tui_app.create ~width:160 ~height:45 tui

let bench name frames f =
  for _ = 1 to 3 do
    f ()
  done;
  Gc.full_major ();
  let a0 = Gc.allocated_bytes () in
  let batch () =
    let t0 = Unix.gettimeofday () in
    for _ = 1 to frames do
      f ()
    done;
    (Unix.gettimeofday () -. t0) *. 1000. /. float_of_int frames
  in
  let ms = min (batch ()) (min (batch ()) (batch ())) in
  let alloc_kb =
    (Gc.allocated_bytes () -. a0) /. 1024. /. float_of_int (frames * 3)
  in
  Printf.printf "%s frame=%.3fms alloc=%.1fKB/frame\n%!" name ms alloc_kb;
  (ms, alloc_kb)

let () =
  (* width semantics preserved by the ASCII fast path *)
  check "ascii width" (Tui.text_width "hello" = 5);
  check "ansi width" (Tui.text_width "\027[38;2;1;2;3mhello\027[0m" = 5);
  check "osc width" (Tui.text_width "\027]8;;http://x\007link\027]8;;\007" = 4);
  check "cjk width" (Tui.text_width "中文" = 4);
  check "control width" (Tui.text_width "a\001b\127c" = 3);
  check "crlf width" (Tui.text_width "a\r\nb" = 4);
  check "lone esc width" (Tui.text_width "a\027b" = 2);
  (* style byte shape preserved *)
  let c = { Tui_theme.r = 10; g = 20; b = 30; a = 255 } in
  check "style fg"
    (Tui_theme.style ~fg:c "x" = "\027[38;2;10;20;30mx\027[0m");
  check "style bold+bg"
    (Tui_theme.style ~bold:true ~bg:c "x"
     = "\027[1;48;2;10;20;30mx\027[0m");
  check "style plain" (Tui_theme.style "x" = "x");
  let state = long_state 400 in
  let steady_ms, steady_alloc =
    bench "steady400" 30 (fun () -> ignore (Tui_app.image_of_state state))
  in
  let typing_state = ref state in
  let typing_ms, _ =
    bench "typing400" 30 (fun () ->
        typing_state :=
          fst
            (Tui_app.step_term_event !typing_state (`Key (`ASCII 'x', [])));
        ignore (Tui_app.image_of_state !typing_state))
  in
  let wide = ref true in
  let resize_ms, _ =
    bench "resize400" 30 (fun () ->
        wide := not !wide;
        let w = if !wide then 160 else 120 in
        ignore (Tui_app.render_lines ~width:w ~height:45 state))
  in
  let live_text =
    ref
      (String.concat "\n\n"
         (List.init 40 (fun i ->
              Printf.sprintf
                "Paragraph %d with **bold** and `code` and enough \
                 plain words to wrap across the terminal width \
                 several times over for the streaming renderer."
                i)))
  in
  let stream_ms, stream_alloc =
    bench "stream_live" 30 (fun () ->
        live_text := !live_text ^ " token";
        ignore
          (Tui_message.message_lines ~width:114
             (Message.assistant_text ~agent:"build" ~model !live_text)))
  in
  check "steady frame < 16ms" (steady_ms < 16.);
  check "typing frame < 16ms" (typing_ms < 16.);
  check "resize frame < 16ms" (resize_ms < 16.);
  check "stream frame < 16ms" (stream_ms < 16.);
  check "steady alloc < 800KB/frame" (steady_alloc < 800.);
  check "stream alloc < 300KB/frame" (stream_alloc < 300.);
  print_endline "test_smooth ok"
