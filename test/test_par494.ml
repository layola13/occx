(* par494: composer/home scan vs opencode v2.6.6 (source read as
   text only: TS component/prompt/index.tsx submitInner and the
   cli-rs twin prompt/submit.rs run).

   Divergence fixed: prompt.queue read its blank/exit-word checks
   off the paste-expanded text. Both twins trim the unexpanded
   composer text for those checks (index.tsx:1298-1303
   trimmed/exitWord from store.prompt.text, expansion after;
   submit.rs:39-52 likewise) and only argumentSlash reads the
   expanded text. So a folded chip whose content is "exit"
   queues as a literal prompt, a whitespace-content chip queues
   instead of reading as blank, and an "exit" draft carrying an
   empty-label chip still cannot queue -- ococ warned/swallowed
   all three the other way.

   Checked and already matching, not moved: shell entry/exit
   layers (! empty-only, esc, ctrl+c empty-only, backspace at
   offset 0), paste folding threshold/repeat-expand, clear
   retention (pasted/files/agents, not skills), history move
   edited-entry refusal, stash enablement, mention/slash
   triggers, parseFileLineRange/parseSlashHead edges, home and
   prompt footer thresholds/layout, queued dock label. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par494: " ^ name)

let make_state () =
  let session = Session.create_new ~title:"Par494" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  (* a running turn, so a queued prompt parks instead of driving *)
  fst (Tui_app.submit_prompt state "busy")

let chip_input ~text ~label ~content =
  let input = Tui_input.of_text text in
  {
    input with
    Tui_input.pasted =
      [
        {
          Tui_input.text = content;
          label;
          start = 0;
          stop = String.length label;
        };
      ];
  }

let queue state input =
  Tui_app.dispatch_command { state with Tui_app.input } "prompt.queue"
  |> fst

let () =
  (* folded chip whose content is an exit word queues as text *)
  let label = "[Pasted ~3 lines]" in
  let state =
    queue (make_state ())
      (chip_input ~text:(label ^ " ") ~label ~content:"exit")
  in
  (match state.Tui_app.queued with
   | [ entry ] ->
       check "chip exit queues expanded"
         (String.trim entry.Tui_app.pending_text = "exit")
   | _ -> check "chip exit queues one prompt" false);
  check "chip exit no warning"
    (state.Tui_app.toast <> Some "This prompt cannot be queued");
  (* whitespace-content chip is not a blank composer *)
  let state =
    queue (make_state ())
      (chip_input ~text:(label ^ " ") ~label ~content:"   ")
  in
  check "whitespace chip queues" (List.length state.Tui_app.queued = 1);
  (* an exit-word draft stays unqueueable even when an
     empty-label chip expands it into a longer prompt *)
  let input = Tui_input.of_text "exit" in
  let input =
    {
      input with
      Tui_input.pasted =
        [ { Tui_input.text = " please"; label = ""; start = 4; stop = 4 } ];
    }
  in
  let state = queue (make_state ()) input in
  check "exit draft not queued" (state.Tui_app.queued = []);
  check "exit draft warns"
    (state.Tui_app.toast = Some "This prompt cannot be queued");
  check "exit draft kept" (state.Tui_app.input.Tui_input.text = "exit");
  (* plain exit word still cannot queue *)
  let state = queue (make_state ()) (Tui_input.of_text " quit ") in
  check "plain quit not queued" (state.Tui_app.queued = []);
  check "plain quit warns"
    (state.Tui_app.toast = Some "This prompt cannot be queued");
  (* argument slash still reads the expanded text: a chip whose
     content is /cd ... cannot queue *)
  let state =
    queue (make_state ())
      (chip_input ~text:(label ^ " ") ~label ~content:"/cd /tmp")
  in
  check "chip argument slash not queued" (state.Tui_app.queued = []);
  check "chip argument slash warns"
    (state.Tui_app.toast = Some "This prompt cannot be queued");
  (* blank composer still swallows the queue key silently *)
  let state = queue (make_state ()) (Tui_input.of_text "   ") in
  check "blank not queued" (state.Tui_app.queued = []);
  check "blank no warning"
    (state.Tui_app.toast <> Some "This prompt cannot be queued")
