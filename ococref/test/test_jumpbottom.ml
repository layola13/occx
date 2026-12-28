open Ocaml_opencode_lib

(* routes/session session-jump-to-latest: height-1 row under
   the scrollbox, right-aligned "Jump to latest ↓", shown only
   while away from the bottom; onMouseUp=toBottom re-sticks. *)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let long_state () =
  let session = Session.create_new ~title:"Jump" () in
  for i = 1 to 60 do
    Session.add_user session (Printf.sprintf "question-%02d" i);
    ignore
      (Session.add_message session
         (Message.assistant_text ~agent:"build"
            ~model:
              { Message.id = "test-model"; providerID = "test"; variant = None }
            (Printf.sprintf "answer-%02d" i)))
  done;
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:80 ~height:30 tui

let lines state =
  Tui_app.render_lines ~color:false ~width:80 ~height:30 state

let step state event = fst (Tui_app.step_term_event state event)

let label = "Jump to latest \u{2193}"

let find_label state =
  let rec go y = function
    | [] -> None
    | line :: rest ->
        if String.trim line = label then Some (y, line) else go (y + 1) rest
  in
  go 0 (lines state)

let () =
  let state = long_state () in
  (* sticky bottom: no button, last answer visible *)
  assert (find_label state = None);
  assert (contains (String.concat "\n" (lines state)) "answer-60");
  (* scroll up: button appears, right-aligned in its row *)
  let rec page_up state n =
    if n = 0 then state
    else page_up (step state (`Key (`Page `Up, []))) (n - 1)
  in
  let up = page_up state 3 in
  assert (up.Tui_app.transcript_offset <> None);
  let y, line =
    match find_label up with Some v -> v | None -> assert false
  in
  (* right-aligned: label ends at the content column edge
     (width 80, session padding 2 each side) *)
  let trimmed_right =
    let rec strip s =
      if s <> "" && s.[String.length s - 1] = ' ' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip line
  in
  assert (Tui.text_width trimmed_right >= 76);
  assert (contains trimmed_right label);
  (* row sits above the prompt box *)
  let prompt_y =
    let rec go i = function
      | [] -> 99
      | l :: rest -> if contains l "Build" then i else go (i + 1) rest
    in
    go 0 (lines up)
  in
  assert (y < prompt_y);
  (* hover motion over the button sets latest_hovered *)
  let x = Tui.text_width trimmed_right - 2 in
  let hovered = step up (`Hover (x, y)) in
  assert hovered.Tui_app.latest_hovered;
  let unhovered = step hovered (`Hover (5, 5)) in
  assert (not unhovered.Tui_app.latest_hovered);
  (* click (press+release) jumps to bottom and re-sticks *)
  let clicked = step up (`Mouse (`Press `Left, (x, y), [])) in
  let clicked = step clicked (`Mouse (`Release, (x, y), [])) in
  assert (clicked.Tui_app.transcript_offset = None);
  assert (not clicked.Tui_app.latest_hovered);
  assert (find_label clicked = None);
  assert (contains (String.concat "\n" (lines clicked)) "answer-60");
  (* scrolling back down to the bottom also hides it *)
  let rec page_down state n =
    if n = 0 then state
    else page_down (step state (`Key (`Page `Down, []))) (n - 1)
  in
  let back = page_down up 10 in
  assert (back.Tui_app.transcript_offset = None);
  assert (find_label back = None);
  (* short transcript never shows it *)
  let session = Session.create_new ~title:"Short" () in
  Session.add_user session "hi";
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let short = Tui_app.create ~width:80 ~height:30 tui in
  let short = step short (`Key (`Page `Up, [])) in
  assert (find_label short = None);
  print_endline "test_jumpbottom ok"
