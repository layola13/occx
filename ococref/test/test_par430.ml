(* par430: composer/home parity vs opencode v2.6.6 (read as
   text only).

   - feature-plugins/prompt/btw.tsx: /btw runs session.generate
     with the side-question instructions; pending++ shows the
     /btw spinner in prompt.footer.status, the Answer dialog
     opens only when the answer lands (trimmed), an error
     toasts, and pending-- runs either way. It never opened an
     empty Answer dialog up front.
   - routes/session/composer/jobs-tab.tsx has no empty fallback
     row and terminals-tab.tsx always ends in + New terminal;
     neither invents a "No scripts"/"No terminals" label.
   - prompt/draft-stash.ts appendToSessionPrompt and
     clearRestoredSessionPrompt are composer.set (input.setText),
     so the textarea undo/redo stacks do not survive an
     append/remove of a restored prompt. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par430: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let make_state () =
  let session = Session.create_new ~title:"Par430" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:100 ~height:30 tui

let render state =
  String.concat "\n"
    (Tui_app.render_lines ~color:false ~width:100 ~height:30 state)

let enter = `Key (`ASCII 'M', [ `Ctrl ])

let () =
  (* --- btw generate prompt: instructions + blank line + raw
     question --- *)
  check "btw prompt exact"
    (Tui_app.btw_generate_prompt "why sky"
     = "The user is asking a quick side question about the conversation \
        so far. Answer directly and concisely in markdown from what you \
        already know. Do not call any tools and do not take any \
        actions.\n\nwhy sky");
  (* --- slash /btw: pending spinner, no empty dialog --- *)
  let state, action =
    Tui_app.submit_prompt (make_state ()) "/btw  why sky  "
  in
  check "btw slash command" (action = Tui_app.Command "btw:why sky");
  check "btw slash pending" (state.Tui_app.btw_pending = 1);
  check "btw slash no dialog yet" (state.Tui_app.panel = None);
  check "btw slash animates" (Tui_app.animation_active state);
  check "btw footer spinner" (contains (render state) "/btw");
  (* --- answer lands: trimmed, dialog opens, pending settles --- *)
  Tui_app.notify_btw_result ~question:"why sky"
    (Ok "  because scattering\n");
  let state = Tui_app.apply_btw_results state in
  check "btw answer pending settled" (state.Tui_app.btw_pending = 0);
  check "btw answer panel"
    (Option.map fst state.Tui_app.panel = Some Tui_app.Btw);
  check "btw answer trimmed"
    (state.Tui_app.btw_answer = "because scattering");
  check "btw answer question" (state.Tui_app.btw_question = "why sky");
  check "btw answer rendered"
    (contains (render state) "because scattering");
  (* --- error lands: toast, no dialog, pending settles --- *)
  let state, action =
    Tui_app.submit_prompt (make_state ()) "/btw why sky"
  in
  check "btw error command" (action = Tui_app.Command "btw:why sky");
  Tui_app.notify_btw_result ~question:"why sky" (Error "boom failure");
  let state = Tui_app.apply_btw_results state in
  check "btw error pending settled" (state.Tui_app.btw_pending = 0);
  check "btw error no dialog" (state.Tui_app.panel = None);
  check "btw error toast" (contains (render state) "boom failure");
  (* --- dialog prompt: raw whitespace question still submits,
     pending instead of an immediate empty dialog --- *)
  let state = Tui_app.open_btw_prompt (make_state ()) in
  let state = { state with Tui_app.rename_text = "   " } in
  let state, action = Tui_app.step_term_event state enter in
  check "btw dialog command" (action = Tui_app.Command "btw:   ");
  check "btw dialog pending" (state.Tui_app.btw_pending = 1);
  check "btw dialog no answer panel yet" (state.Tui_app.panel = None);
  check "btw dialog question raw" (state.Tui_app.btw_question = "   ");
  Tui_app.notify_btw_result ~question:"   " (Ok "blank");
  let state = Tui_app.apply_btw_results state in
  check "btw dialog settled" (state.Tui_app.btw_pending = 0);
  (* --- two in flight: count and completion order --- *)
  let state = make_state () in
  let state, _ = Tui_app.submit_prompt state "/btw one" in
  let state, _ = Tui_app.submit_prompt state "/btw two" in
  check "btw two pending" (state.Tui_app.btw_pending = 2);
  Tui_app.notify_btw_result ~question:"one" (Ok "first");
  Tui_app.notify_btw_result ~question:"two" (Ok "second");
  let state = Tui_app.apply_btw_results state in
  check "btw two settled" (state.Tui_app.btw_pending = 0);
  check "btw last answer wins"
    (state.Tui_app.btw_question = "two"
     && state.Tui_app.btw_answer = "second");
  (* --- composer empty rows: jobs/terminals invent none --- *)
  let render_composer composer =
    String.concat "\n"
      (Tui_sidebar.render_composer ~width:60 composer)
  in
  let jobs =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:[ Tui_sidebar.Jobs ] ()
  in
  check "jobs empty text" (Tui_sidebar.composer_empty_text jobs = "");
  check "jobs no invented row"
    (not (contains (render_composer jobs) "No scripts"));
  let terminals =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:[ Tui_sidebar.Terminals ]
      ~entries:[ (Tui_sidebar.Terminals, [ "+ New terminal" ]) ]
      ()
  in
  check "terminals empty text"
    (Tui_sidebar.composer_empty_text terminals = "");
  check "terminals new row"
    (contains (render_composer terminals) "+ New terminal");
  let shell =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:[ Tui_sidebar.Shell ] ()
  in
  check "shell empty row kept"
    (contains (render_composer shell) "No shell commands");
  (* --- restored append/remove is composer.set: undo/redo die --- *)
  let entry : Tui_input.history_entry =
    {
      text = "restored prompt";
      mode = Normal;
      pasted = [];
      mentions = [];
      files = [];
    }
  in
  let step state event = fst (Tui_input.step state event) in
  let input = Tui_input.of_text "draft" in
  let input = step input (Tui_input.Char "x") in
  check "undo armed before append" (input.Tui_input.undo <> []);
  let input = Tui_input.append_entry input entry in
  check "append text"
    (input.Tui_input.text = "draftx\n\nrestored prompt");
  check "append clears undo/redo"
    (input.Tui_input.undo = [] && input.Tui_input.redo = []);
  let input = step input Tui_input.Undo in
  check "undo after append is no-op"
    (input.Tui_input.text = "draftx\n\nrestored prompt");
  let input = step input (Tui_input.Char "y") in
  check "undo re-armed by typing" (input.Tui_input.undo <> []);
  let input = Tui_input.remove_restored input entry in
  check "remove text" (input.Tui_input.text = "draftx\n\ny");
  check "remove clears undo/redo"
    (input.Tui_input.undo = [] && input.Tui_input.redo = []);
  let input = step input Tui_input.Undo in
  check "undo after remove is no-op" (input.Tui_input.text = "draftx\n\ny")
