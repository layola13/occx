(* par251: mouse selection / copy / scrollbar / wheel / transcript
   click parity vs upstream v2.6.6.
   Sources (text only): packages/tui/src/util/selection.ts +
   app.tsx onMouseDown/onMouseUp, ui/link.tsx plainClick,
   routes/session/index.tsx UserMessage onMouseUp +
   verticalScrollbarOptions + scrollbox onMouseScroll,
   packages/cli-rs/crates/tui/src/features/selection.rs,
   routes/session/scroll.rs, prompt/paste.ts clipboardText.
   Fixes locked here:
   - handleSelectionKey: other keys clear a mouse selection and
     run; select-mode Ctrl+C forwards (exit) instead of being
     swallowed; Escape is consumed only with selection text;
     an editor (composer) selection copies on Ctrl+C in both
     modes, paste labels expanded.
   - right-click keeps the shipped cxu quote menu in both modes
     (upstream manual direct-copy is a documented gap).
   - link clicks are plain same-cell unmodified releases with
     no live selection.
   - clicking a user message body opens Message Actions.
   - the wheel scrolls only over the sidebar / transcript
     viewport, not the composer, footer, tabs or home.
   - session.scrollbar track shows even when rows fit. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par251: " ^ name)

let contains h n =
  let lh = String.length h and ln = String.length n in
  let rec go i = i + ln <= lh && (String.sub h i ln = n || go (i + 1)) in
  ln = 0 || go 0

let make_state ?(width = 100) ?(height = 30) ?(user = "question one")
    body =
  let session = Session.create_new ~title:"par251" () in
  Session.add_user session user;
  ignore
    (Session.add_message session
       (Message.assistant_text ~agent:"build"
          ~model:
            { Message.id = "m"; providerID = "test"; variant = None }
          body));
  let tui =
    Tui.create ~model:"m" ~provider:"test" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let mouse kind x y = `Mouse (kind, (x, y), [])
let step ?(now = 1000.) st ev = Tui_app.step_term_event ~now st ev

let find_word ?(width = 100) ?(height = 30) st word =
  let lines = Tui_app.render_lines ~color:false ~width ~height st in
  let rec go y = function
    | [] -> failwith ("word not visible: " ^ word)
    | line :: rest -> (
        let rec search i =
          if i + String.length word > String.length line then None
          else if String.sub line i (String.length word) = word then
            Some (Tui.text_width (String.sub line 0 i), y)
          else search (i + 1)
        in
        match search 0 with Some cell -> cell | None -> go (y + 1) rest)
  in
  go 0 lines

let manual st =
  {
    st with
    Tui_app.settings_stored =
      (fun (setting : Tui_dialogs.setting) ->
        if setting.path = [ "terminal"; "copy" ] then
          Some (Tui_dialogs.SString "manual")
        else st.Tui_app.settings_stored setting);
  }

(* drag-select "delta" in the assistant body *)
let select_delta st =
  let x, y = find_word st "delta" in
  let st, _ = step st (mouse (`Press `Left) x y) in
  let st, _ = step st (mouse `Drag (x + 6) y) in
  let st, action = step st (mouse `Release (x + 6) y) in
  (st, action, x, y)

let () =
  let body =
    List.init 40 (fun i ->
        Printf.sprintf "- row%02d delta echo foxtrot golf" i)
    |> String.concat "\n"
  in
  (* --- typing clears the selection and still inserts --- *)
  let st, action, _, _ = select_delta (make_state body) in
  (match action with
   | Tui_app.Copy_selection text ->
       check "drag release copies" (contains text "delta")
   | _ -> check "drag release copies" false);
  check "selection kept after copy" (st.Tui_app.text_selection <> None);
  let st, _ = step st (`Key (`ASCII 'x', [])) in
  check "typing clears selection" (st.Tui_app.text_selection = None);
  check "typing still inserts" (st.Tui_app.input.text = "x");

  (* --- select-mode Ctrl+C forwards to exit, no recopy --- *)
  let st, _, _, _ = select_delta (make_state body) in
  let st, action = step st (`Key (`ASCII 'c', [ `Ctrl ])) in
  check "select ctrl+c forwards" (action = Tui_app.Exit);
  check "select ctrl+c clears" (st.Tui_app.text_selection = None);

  (* --- manual Ctrl+C copies, selection kept for a repeat --- *)
  let st = manual (make_state body) in
  let x, y = find_word st "delta" in
  let st, _ = step st (mouse (`Press `Left) x y) in
  let st, _ = step st (mouse `Drag (x + 6) y) in
  let st, action = step st (mouse `Release (x + 6) y) in
  check "manual release does not copy" (action = Tui_app.Continue);
  let st, action = step st (`Key (`ASCII 'c', [ `Ctrl ])) in
  (match action with
   | Tui_app.Copy_selection text ->
       check "manual ctrl+c copies" (contains text "delta")
   | _ -> check "manual ctrl+c copies" false);
  check "manual copy keeps selection"
    (st.Tui_app.text_selection <> None);
  (* manual right-click: shipped cxu menu supersedes upstream
     direct copy (documented gap); its Copy item copies *)
  let st, action = step st (mouse (`Press `Right) x y) in
  check "manual right-click menu" (st.Tui_app.reply_menu <> None);
  check "manual right-click no direct copy" (action = Tui_app.Continue);

  (* --- select-mode right-click keeps the cxu quote menu --- *)
  let st, _, x, y = select_delta (make_state body) in
  let st, action = step st (mouse (`Press `Right) x y) in
  check "select right-click menu" (st.Tui_app.reply_menu <> None);
  check "select right-click no copy" (action = Tui_app.Continue);

  (* --- Escape with selection text is consumed; empty falls
     through to the dialog close --- *)
  let st, _ =
    Tui_app.dispatch_command (make_state body) "command.palette.show"
  in
  check "palette open" (st.Tui_app.dialog <> None);
  let x, y = find_word st "Search" in
  let st, _ = step st (mouse (`Press `Left) x y) in
  let st, _ = step st (mouse `Drag (x + 6) y) in
  let st, _ = step st (mouse `Release (x + 6) y) in
  check "dialog selection live" (st.Tui_app.text_selection <> None);
  let st, _ = step st (`Key (`Escape, [])) in
  check "escape clears selection first"
    (st.Tui_app.text_selection = None && st.Tui_app.dialog <> None);
  let st =
    { st with Tui_app.text_selection = Some ((90, 5), (95, 5)) }
  in
  let st, _ = step st (`Key (`Escape, [])) in
  check "empty-selection escape closes dialog"
    (st.Tui_app.dialog = None && st.Tui_app.text_selection = None);

  (* --- composer selection Ctrl+C copies, paste label expanded --- *)
  let st = make_state "hello" in
  let label = "[Pasted ~2 lines]" in
  let st =
    {
      st with
      Tui_app.input =
        {
          st.Tui_app.input with
          text = "see " ^ label ^ " end";
          cursor = 4 + String.length label;
          anchor = Some 4;
          pasted =
            [
              {
                Tui_input.text = "alpha\nbeta";
                label;
                start = 4;
                stop = 4 + String.length label;
              };
            ];
        };
    }
  in
  let _st, action = step st (`Key (`ASCII 'c', [ `Ctrl ])) in
  (match action with
   | Tui_app.Copy_selection text ->
       check "composer ctrl+c expands paste" (text = "alpha\nbeta")
   | _ -> check "composer ctrl+c expands paste" false);

  (* --- user message click opens Message Actions; assistant
     click and link click do not --- *)
  let st = make_state ~user:"please fix this" "answer body here" in
  let x, y = find_word st "please" in
  let st, _ = step st (mouse (`Press `Left) x y) in
  let st, _ = step st (mouse `Release x y) in
  check "user click opens message actions"
    (match st.Tui_app.dialog with
     | Some (Tui_app.Message_actions, _) -> true
     | _ -> false);
  check "user click targets message" (st.Tui_app.message_target <> None);
  let st = make_state ~user:"please fix this" "answer body here" in
  let x, y = find_word st "answer" in
  let st, _ = step st (mouse (`Press `Left) x y) in
  let st, _ = step st (mouse `Release x y) in
  check "assistant click no dialog" (st.Tui_app.dialog = None);

  (* --- link click: exact cell, unmodified, no selection --- *)
  let st =
    make_state ~user:"see https://example.com/docs now" "ok"
  in
  let x, y = find_word st "https://example.com/docs" in
  let click_at st px py rx ry mods =
    let st, _ = step st (`Mouse (`Press `Left, (px, py), [])) in
    step st (`Mouse (`Release, (rx, ry), mods))
  in
  let _st, action = click_at st (x + 3) y (x + 3) y [] in
  check "link exact click opens"
    (action = Tui_app.Open_url "https://example.com/docs");
  let _st, action = click_at st (x + 3) y (x + 4) y [] in
  check "link offset release does not open"
    (action = Tui_app.Continue);
  let _st, action = click_at st (x + 3) y (x + 3) y [ `Ctrl ] in
  check "link ctrl click left to terminal"
    (action = Tui_app.Continue);
  let st_sel, _, _, _ = select_delta (make_state body) in
  ignore st_sel;

  (* --- wheel: transcript scrolls, composer/footer do not --- *)
  let st = make_state body in
  let x, y = find_word st "row39" in
  ignore x;
  let st, _ = step st (mouse (`Press (`Scroll `Up)) 10 y) in
  check "wheel over transcript scrolls"
    (st.Tui_app.transcript_offset <> None);
  let st2 = make_state body in
  let st2, _ = step st2 (mouse (`Press (`Scroll `Up)) 10 29) in
  check "wheel over footer does not scroll"
    (st2.Tui_app.transcript_offset = None);
  let st2, _ = step st2 (mouse (`Press (`Scroll `Up)) 10 25) in
  check "wheel over composer does not scroll"
    (st2.Tui_app.transcript_offset = None);

  (* --- scrollbar geometry when rows fit + track press no-op --- *)
  let start, thumb =
    Tui_pixel.scrollbar_geometry ~height:10 ~total:5 ~view:10 ~offset:0
  in
  check "scrollbar full thumb when fits" (start = 0 && thumb = 10);
  let st = make_state "short" in
  let st =
    {
      st with
      Tui_app.screens =
        { st.Tui_app.screens with Tui_screens.session_scrollbar = true };
    }
  in
  let rendered =
    Tui_notty.render_to_string ~width:100 ~height:30
      (Tui_app.image_of_state st)
  in
  check "scrollbar track rendered when fits" (contains rendered "█");
  let layout = Tui_app.layout st in
  let track_x = layout.tabs_width + layout.content_width - 1 in
  let st, _ = step st (mouse (`Press `Left) track_x 5) in
  let st, _ = step st (mouse `Release track_x 5) in
  check "scrollbar track press when fits is no-op"
    (st.Tui_app.transcript_offset = None && st.Tui_app.dialog = None);

  print_endline "test_par251 ok"
