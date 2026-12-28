(* par289: mouse/selection/copy/scrollbar/wheel second pass vs
   upstream v2.6.6 (par251 covered the first pass).
   Sources (text only): packages/tui/src/ui/dialog.tsx backdrop
   dismiss flag, component/prompt/index.tsx textarea onMouseDown
   (focus/cursor, pasted extmark expand) + util/selection.ts
   copyOnSelectRelease, component/prompt/autocomplete.tsx row
   onMouseMove/onMouseDown moveTo + onMouseUp select + scrollbox
   wheel syncSelectionWindow.
   Fixes locked here:
   - dialog backdrop: a press inside the dialog, or a press
     outside with a live selection, does not close on the
     outside release; a plain outside press/release still does.
   - composer textarea: click places the cursor, drag selects
     editor text (highlighted, copy-on-select release copies),
     double-click selects the word, clicking a pasted chip
     expands it.
   - autocomplete popup: hover/press moveTo, release selects
     the moveTo row, wheel scrolls the window and reconciles
     the selection. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par289: " ^ name)

let contains h n =
  let lh = String.length h and ln = String.length n in
  let rec go i = i + ln <= lh && (String.sub h i ln = n || go (i + 1)) in
  ln = 0 || go 0

let make_state ?(width = 100) ?(height = 30) body =
  let session = Session.create_new ~title:"par289" () in
  Session.add_user session "question one";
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
  let candidates =
    {
      Tui_input.no_candidates with
      commands =
        List.init 20 (fun i ->
            let name = Printf.sprintf "cmd%02d" i in
            Tui_input.completion_option ~kind:Tui_input.OCommand
              ~display:("/" ^ name) ~takes_arguments:true name);
    }
  in
  Tui_app.create ~width ~height ~candidates tui

let mouse kind x y = `Mouse (kind, (x, y), [])
let step ?(now = 1000.) st ev = Tui_app.step_term_event ~now st ev

let find_word st word =
  let lines =
    Tui_app.render_lines ~color:false ~width:100 ~height:30 st
  in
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

let set_input st text =
  {
    st with
    Tui_app.input =
      {
        st.Tui_app.input with
        Tui_input.text = text;
        cursor = String.length text;
        anchor = None;
      };
  }

let () =
  let body =
    List.init 40 (fun i ->
        Printf.sprintf "- row%02d delta echo foxtrot golf" i)
    |> String.concat "\n"
  in
  (* --- dialog backdrop dismiss flag --- *)
  let st, _ =
    Tui_app.dispatch_command (make_state body) "command.palette.show"
  in
  check "palette open" (st.Tui_app.dialog <> None);
  (* plain outside press+release closes *)
  let st1, _ = step st (mouse (`Press `Left) 1 1) in
  let st1, _ = step st1 (mouse `Release 1 1) in
  check "outside click closes dialog" (st1.Tui_app.dialog = None);
  (* press inside, release outside keeps it *)
  let x, y = find_word st "Search" in
  let st2, _ = step st (mouse (`Press `Left) x y) in
  let st2, _ = step st2 (mouse `Release 1 1) in
  check "inside press outside release keeps dialog"
    (st2.Tui_app.dialog <> None);
  (* live selection, outside press+release keeps it; the next
     plain outside click closes *)
  let st3 =
    { st with Tui_app.text_selection = Some ((x, y), (x + 6, y)) }
  in
  let st3, _ = step st3 (mouse (`Press `Left) 1 1) in
  let st3, _ = step st3 (mouse `Release 1 1) in
  check "selection outside click keeps dialog"
    (st3.Tui_app.dialog <> None);
  let st3, _ = step st3 (mouse (`Press `Left) 1 1) in
  let st3, _ = step st3 (mouse `Release 1 1) in
  check "second outside click closes dialog"
    (st3.Tui_app.dialog = None);

  (* --- composer click places cursor, drag selects + copies --- *)
  let st = set_input (make_state "hello") "alpha beta gamma" in
  let x, y = find_word st "beta" in
  let st, _ = step st (mouse (`Press `Left) (x + 2) y) in
  check "composer click cursor" (st.Tui_app.input.cursor = 8);
  let st, _ = step st (mouse `Release (x + 2) y) in
  check "composer click no selection"
    (Tui_input.selected_text st.Tui_app.input = "");
  (* drag from alpha to gamma *)
  let x, y = find_word st "alpha" in
  let st, _ = step ~now:2000. st (mouse (`Press `Left) x y) in
  let st, _ = step ~now:2000. st (mouse `Drag (x + 10) y) in
  check "composer drag selects"
    (Tui_input.selected_text st.Tui_app.input = "alpha beta");
  (* selection is highlighted in the render *)
  let rendered =
    Tui_app.render_lines ~color:false ~width:100 ~height:30 st
    |> String.concat "\n"
  in
  check "composer selection highlighted" (contains rendered "\027[7m");
  let _st, action = step ~now:2000. st (mouse `Release (x + 10) y) in
  (match action with
   | Tui_app.Copy_selection text ->
       check "composer drag release copies" (text = "alpha beta")
   | _ -> check "composer drag release copies" false);
  (* double-click selects the word *)
  let st = set_input (make_state "hello") "alpha beta gamma" in
  let x, y = find_word st "beta" in
  let st, _ = step ~now:3000. st (mouse (`Press `Left) (x + 1) y) in
  let st, _ = step ~now:3000. st (mouse `Release (x + 1) y) in
  let st, _ = step ~now:3000.2 st (mouse (`Press `Left) (x + 1) y) in
  check "composer double-click word"
    (Tui_input.selected_text st.Tui_app.input = "beta");
  let _st, action = step ~now:3000.2 st (mouse `Release (x + 1) y) in
  (match action with
   | Tui_app.Copy_selection text ->
       check "composer double-click copies" (text = "beta")
   | _ -> check "composer double-click copies" false);
  (* clicking a pasted chip expands it *)
  let label = "[Pasted ~2 lines]" in
  let st = set_input (make_state "hello") ("see " ^ label ^ " end") in
  let st =
    {
      st with
      Tui_app.input =
        {
          st.Tui_app.input with
          Tui_input.pasted =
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
  let x, y = find_word st "Pasted" in
  let st, _ = step ~now:4000. st (mouse (`Press `Left) x y) in
  check "pasted chip click expands"
    (st.Tui_app.input.text = "see alpha\nbeta end"
    && st.Tui_app.input.pasted = []);

  (* --- autocomplete mouse: hover moveTo, release selects,
     wheel reconciles --- *)
  let st = make_state "hello" in
  let st, _ = step st (`Key (`ASCII '/', [])) in
  (match st.Tui_app.input.autocomplete with
   | Some ac ->
       check "autocomplete opens" (List.length ac.options > 12)
   | None -> check "autocomplete opens" false);
  let lines =
    Tui_app.render_lines ~color:false ~width:100 ~height:30 st
  in
  (* popup rows sit directly above the prompt box; the first
     option row is the topmost row carrying the rail glyph
     above the composer *)
  let opt_rows =
    lines
    |> List.mapi (fun y line -> (y, line))
    |> List.filter (fun (_, line) -> contains line "┃ /")
    |> List.map fst
  in
  check "autocomplete rows rendered" (List.length opt_rows >= 10);
  let first_row = List.hd opt_rows in
  (* hover the third row *)
  let st, _ = step st (`Hover (10, first_row + 2)) in
  (match st.Tui_app.input.autocomplete with
   | Some ac -> check "autocomplete hover moveTo" (ac.selected = 2)
   | None -> check "autocomplete hover moveTo" false);
  (* wheel down over the popup scrolls + reconciles *)
  let st, _ =
    step st (mouse (`Press (`Scroll `Down)) 10 (first_row + 2))
  in
  (match st.Tui_app.input.autocomplete with
   | Some ac ->
       check "autocomplete wheel reconciles"
         (st.Tui_app.autocomplete_offset = 3 && ac.selected = 3)
   | None -> check "autocomplete wheel reconciles" false);
  let st, _ =
    step st (mouse (`Press (`Scroll `Up)) 10 (first_row + 2))
  in
  (match st.Tui_app.input.autocomplete with
   | Some ac ->
       check "autocomplete wheel up"
         (st.Tui_app.autocomplete_offset = 0 && ac.selected = 3)
   | None -> check "autocomplete wheel up" false);
  (* press a row then release on another: select() runs the
     press row *)
  let lines =
    Tui_app.render_lines ~color:false ~width:100 ~height:30 st
  in
  let opt_rows =
    lines
    |> List.mapi (fun y line -> (y, line))
    |> List.filter (fun (_, line) -> contains line "┃ /")
    |> List.map fst
  in
  let first_row = List.hd opt_rows in
  let before =
    match st.Tui_app.input.autocomplete with
    | Some ac -> List.nth ac.options 1
    | None -> failwith "autocomplete closed early"
  in
  let st, _ = step ~now:5000. st (mouse (`Press `Left) 10 (first_row + 1)) in
  (match st.Tui_app.input.autocomplete with
   | Some ac -> check "autocomplete press moveTo" (ac.selected = 1)
   | None -> check "autocomplete press moveTo" false);
  let st, _ = step ~now:5000. st (mouse `Release 10 (first_row + 4)) in
  check "autocomplete release selects press row"
    (st.Tui_app.input.autocomplete = None
    && (contains st.Tui_app.input.text ("/" ^ before.value)
       || st.Tui_app.dialog <> None
       || st.Tui_app.panel <> None));

  print_endline "test_par289 ok"
