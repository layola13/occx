(* par394: composer/home parity vs opencode v2.6.6
   (feature-plugins/prompt/btw.tsx + plugin/api.tsx dialog.prompt,
   routes/session/composer/{subagents,terminals}-tab.tsx,
   prompt/frecency.tsx; read as text only).

   - /btw dialog prompt: the dialog value is used raw (only slash
     input is trimmed); empty confirm closes, a whitespace-only
     question still submits, leading/trailing space is kept
   - /btw Answer header: question.replace(/\s+/g, " ") collapses
     every JS-whitespace run (tabs, NBSP, newlines), not just \n
   - composer current row: the selected background composites
     over the raised composer box; builtin themes' selected is
     transparent, so the row paints the raised band, not the
     terminal default a bare transparent segment resets to
   - frecency: String(entry.path) joins nested arrays recursively
     (String([[1,2],3]) = "1,2,3"); Number([[null]]) is
     Number("") = 0, Number([" 2 "]) trims *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par394: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let make_state () =
  let session = Session.create_new ~title:"Par394" () in
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:100 ~height:30 tui

let enter = `Key (`ASCII 'M', [ `Ctrl ])

let () =
  (* --- /btw prompt: raw dialog value --- *)
  let state = Tui_app.open_btw_prompt (make_state ()) in
  let state = { state with Tui_app.rename_text = "   " } in
  let state, action = Tui_app.step_term_event state enter in
  check "btw whitespace submits" (action = Tui_app.Command "btw:   ");
  (* btw.tsx: pending first; the Answer dialog opens on landing *)
  check "btw whitespace pending" (state.Tui_app.btw_pending = 1);
  check "btw whitespace no panel yet" (state.Tui_app.panel = None);
  check "btw whitespace question kept" (state.Tui_app.btw_question = "   ");
  let state = Tui_app.open_btw_prompt (make_state ()) in
  let state = { state with Tui_app.rename_text = "  hi " } in
  let state, action = Tui_app.step_term_event state enter in
  check "btw raw spaces kept" (action = Tui_app.Command "btw:  hi ");
  check "btw raw question kept" (state.Tui_app.btw_question = "  hi ");
  let state = Tui_app.open_btw_prompt (make_state ()) in
  let state, action = Tui_app.step_term_event state enter in
  check "btw empty closes" (action = Tui_app.Continue);
  check "btw empty panel gone" (state.Tui_app.panel = None);

  (* --- /btw header: /\s+/g collapse --- *)
  check "collapse runs"
    (Fuzzy.collapse_js_whitespace "  a\t\tb\u{00a0}c\n\nd "
     = " a b c d ");
  check "collapse feff"
    (Fuzzy.collapse_js_whitespace "a\u{feff}\u{3000}b" = "a b");
  let state =
    Tui_app.open_btw (make_state ()) ~question:"a\t\tb  c" ~answer:"x"
  in
  let text =
    Tui_notty.render_to_string ~width:100 ~height:30
      (Tui_app.image_of_state state)
  in
  check "btw header collapsed" (contains text "a b c");

  (* --- composer current row: raised band under transparent
     selected background --- *)
  let theme = Tui_theme.default in
  check "selected transparent in default theme"
    (Tui_theme.is_transparent theme.background_action_primary.selected);
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:true
      ~current_entry_id:"ses_b"
      ~subagent_all:
        [
          ("ses_a", "Explore: first", "", true);
          ("ses_b", "Explore: current", "", true);
        ]
      ()
  in
  let lines = Tui_sidebar.render_composer ~width:60 composer in
  let current_row = List.nth lines 4 in
  let expected =
    Tui_theme.style ~enabled:true
      ~fg:theme.text_action_primary.selected
      ~bg:theme.background_raised_base "Explore: current"
  in
  check "current row raised bg" (contains current_row expected);

  (* --- frecency nested-array String/Number --- *)
  let entries =
    Prompt_attach.parse_frecency
      "{\"path\":[[1,2],3],\"frequency\":[[null]],\"lastOpen\":5}\n\
       {\"path\":\"a\",\"frequency\":[\" 2 \"],\"lastOpen\":1}\n"
  in
  check "frecency entries" (List.length entries = 2);
  let nested =
    List.find
      (fun (e : Prompt_attach.frecency_entry) ->
        e.frecency_path = "1,2,3")
      entries
  in
  check "frecency nested null frequency" (nested.frequency = 0.);
  check "frecency nested lastOpen" (nested.last_open = 5.);
  let spaced =
    List.find
      (fun (e : Prompt_attach.frecency_entry) -> e.frecency_path = "a")
      entries
  in
  check "frecency array string frequency" (spaced.frequency = 2.);
  print_endline "par394 ok"
