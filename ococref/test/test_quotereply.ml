open Ocaml_opencode_lib

let contains h n =
  let lh = String.length h and ln = String.length n in
  let rec go i = i + ln <= lh && (String.sub h i ln = n || go (i + 1)) in
  ln = 0 || go 0

let state () =
  let session = Session.create_new ~title:"Quote" () in
  Session.add_user session "question one";
  ignore
    (Session.add_message session
       (Message.assistant_text ~finish:"stop" ~agent:"build"
          ~model:
            { Message.id = "m"; providerID = "test"; variant = None }
          "first answer body"));
  Session.add_user session "question two";
  ignore
    (Session.add_message session
       (Message.assistant_text ~finish:"stop" ~agent:"build"
          ~model:
            { Message.id = "m"; providerID = "test"; variant = None }
          "second answer body\nwith two lines"));
  let tui =
    Tui.create ~model:"m" ~provider:"test" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  Tui_app.create ~width:80 ~height:30 tui

let mouse kind x y = `Mouse (kind, (x, y), [])
let step st ev = Tui_app.step_term_event st ev
let plain st =
  Tui_app.render_lines ~color:false ~width:80 ~height:30 st
  |> String.concat "\n"

let glyph_cells st glyph =
  let lines = Tui_app.render_lines ~color:false ~width:80 ~height:30 st in
  let found = ref [] in
  List.iteri
    (fun y line ->
      let n = String.length line and m = String.length glyph in
      let rec search i =
        if i + m <= n then begin
          if String.sub line i m = glyph then
            found := (Tui.text_width (String.sub line 0 i), y) :: !found;
          search (i + 1)
        end
      in
      search 0)
    lines;
  List.rev !found

let click st (x, y) =
  let st, _ = step st (mouse (`Press `Left) x y) in
  step st (mouse `Release x y)

let () =
  (* formatReplyQuote exact shape *)
  assert (Tui_app.format_reply_quote "a\nb" = "> a\n> b\n\n");
  assert (Tui_app.format_reply_quote "a\n\nb" = "> a\n> \n> b\n\n");
  let st = state () in
  (* copy + reply glyphs per assistant footer *)
  assert (List.length (glyph_cells st "\u{29c9}") = 2);
  let replies = glyph_cells st "\u{21a9}" in
  assert (List.length replies = 2);
  (* click reply on second answer: card, no clipboard action *)
  let st, action = click st (List.nth replies 1) in
  assert (action = Tui_app.Continue);
  (match st.Tui_app.reply_target with
   | Some ("Build", "second answer body\nwith two lines") -> ()
   | _ -> assert false);
  let text = plain st in
  assert (contains text "Replying to Build");
  assert (contains text "second answer body with two lines");
  assert (contains text "\u{2715}");
  (* slash command keeps the card *)
  let st, _ = Tui_app.submit_prompt st "/themes" in
  assert (st.Tui_app.reply_target <> None);
  (* ordinary submit folds quote and clears *)
  let st, action = Tui_app.submit_prompt st "my reply" in
  (match action with
   | Tui_app.Submit text ->
       assert (text = "> second answer body\n> with two lines\n\nmy reply")
   | _ -> assert false);
  assert (st.Tui_app.reply_target = None);
  assert (not (contains (plain st) "Replying to"));
  (* /reply quotes last assistant; card close glyph removes *)
  let st, _ = Tui_app.submit_prompt (state ()) "/reply" in
  assert (st.Tui_app.reply_target <> None);
  let close = glyph_cells st "\u{2715}" in
  assert (close <> []);
  let st, _ = click st (List.hd close) in
  assert (st.Tui_app.reply_target = None);
  (* /reply-clear *)
  let st, _ = Tui_app.submit_prompt (state ()) "/reply" in
  let st, _ = Tui_app.submit_prompt st "/reply-clear" in
  assert (st.Tui_app.reply_target = None);
  (* selection right-click menu: Copy selection / Reply with quote *)
  let st = state () in
  let st, _ = step st (mouse (`Press `Left) 2 2) in
  let st, _ = step st (mouse `Drag 40 20) in
  let st, _ = step st (mouse `Release 40 20) in
  assert (st.Tui_app.text_selection <> None);
  let st, action = step st (mouse (`Press `Right) 10 10) in
  assert (action = Tui_app.Continue);
  assert (st.Tui_app.reply_menu <> None);
  let text = plain st in
  assert (contains text "Copy selection");
  assert (contains text "Reply with quote");
  (* menu top is y+1=11, reply item row 12 *)
  let st, action = click st (11, 12) in
  assert (action = Tui_app.Continue);
  assert (st.Tui_app.reply_menu = None);
  (match st.Tui_app.reply_target with
   | Some (_, quoted) -> assert (contains quoted "question one")
   | None -> assert false);
  (* menu copy item still copies *)
  let st = state () in
  let st, _ = step st (mouse (`Press `Left) 2 2) in
  let st, _ = step st (mouse `Drag 40 20) in
  let st, _ = step st (mouse `Release 40 20) in
  let st, _ = step st (mouse (`Press `Right) 10 10) in
  let _st, action = click st (11, 11) in
  (match action with
   | Tui_app.Copy_selection text -> assert (contains text "question one")
   | _ -> assert false);
  (* Esc closes menu *)
  let st = state () in
  let st, _ = step st (mouse (`Press `Left) 2 2) in
  let st, _ = step st (mouse `Drag 40 20) in
  let st, _ = step st (mouse `Release 40 20) in
  let st, _ = step st (mouse (`Press `Right) 10 10) in
  let st, _ = step st (`Key (`Escape, [])) in
  assert (st.Tui_app.reply_menu = None);
  (* user message whole-text quote (Message Actions path) *)
  let st = state () in
  let user =
    Session.history (Tui_app.tui st).Tui.session
    |> List.find (function Message.User _ -> true | _ -> false)
  in
  let st = Tui_app.reply_to_message st user in
  (match st.Tui_app.reply_target with
   | Some ("You", "question one") -> ()
   | _ -> assert false);
  print_endline "test_quotereply ok"
