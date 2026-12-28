(* par566: composer/home rescan vs opencode v2.6.6 (source read
   as text only, never compiled or run: routes/home.tsx,
   component/prompt/{index,autocomplete,metadata,move,
   draft-stash,local-attachment}.tsx/ts, prompt/{attachment,
   codec,content,display,directory-completion,
   directory-recents,frecency,history,mention,parse,part,
   reference-completion,restore,stash,traits}.ts/tsx,
   feature-plugins/{home,prompt}/footer.tsx,
   feature-plugins/prompt/{btw,goal}.tsx,
   routes/session/composer/{index,tabs,subagents-tab,shell-tab,
   scripts-tab,terminals-tab}.tsx/ts, plus the
   appendToSessionPrompt callers in routes/session).

   Gap fixed: the esc-interrupt take-back appends the restored
   prompt with { redoable: false } in the original
   (component/prompt/index.tsx interrupt(), draft-stash.ts
   record() skipped), because its revert is staged and committed
   at once -- a later redo has nothing of it to take back.
   apply_interrupt_revert recorded the segment anyway (both the
   mounted-composer and the stashed-draft branch), so a later
   undo+redo's clearRestoredSessionPrompt would also strip the
   taken-back prompt from the composer. session.undo's staged
   revert (commit=false) keeps the record, as before. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par566: " ^ name)

let make_state () =
  let session = Session.create_new ~title:"Par566" () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  (session, Tui_app.create ~width:120 ~height:36 tui)

let arm state session_id message_id commit =
  {
    state with
    Tui_app.interrupt_revert = Some (session_id, message_id, commit);
  }

(* --- take-back (commit=true): prompt returns, no redo record --- *)

let () =
  let session, state = make_state () in
  Session.add_user session "take me back";
  let user = List.hd (Session.history session) in
  let state =
    arm state (Session.id session) (Message.id user) true
  in
  let state = Tui_app.apply_interrupt_revert state session in
  check "take-back appends the prompt"
    (state.Tui_app.input.Tui_input.text = "take me back");
  check "take-back records no redo segment"
    (state.Tui_app.input.Tui_input.restored = []);
  check "take-back commits the revert" (session.Session.revert = None);
  (* a later clearRestored (redo of some other undo) leaves it *)
  let input = Tui_input.clear_restored state.Tui_app.input in
  check "clear-restored leaves the taken-back prompt"
    (input.Tui_input.text = "take me back")

(* --- undo settle (commit=false): the record stays for redo --- *)

let () =
  let session, state = make_state () in
  Session.add_user session "undo me";
  Session.add_assistant session "answer";
  let user = List.hd (Session.history session) in
  let state =
    arm state (Session.id session) (Message.id user) false
  in
  let state = Tui_app.apply_interrupt_revert state session in
  check "undo settle appends the prompt"
    (state.Tui_app.input.Tui_input.text = "undo me");
  check "undo settle records the redo segment"
    (state.Tui_app.input.Tui_input.restored = [ ("undo me", 0) ]);
  let input = Tui_input.clear_restored state.Tui_app.input in
  check "clear-restored takes the undo prompt back"
    (input.Tui_input.text = "")

(* --- take-back into another tab's stashed draft: same rule --- *)

let () =
  let _current, state = make_state () in
  let session = Session.create_new ~title:"Par566 other" () in
  Session.add_user session "elsewhere";
  let user = List.hd (Session.history session) in
  let state = arm state (Session.id session) (Message.id user) true in
  let state = Tui_app.apply_interrupt_revert state session in
  match List.assoc_opt (Session.id session) state.Tui_app.tab_drafts with
  | None -> check "unmounted take-back stashes a draft" false
  | Some draft ->
      check "unmounted take-back appends the prompt"
        (draft.Tui_input.text = "elsewhere");
      check "unmounted take-back records no redo segment"
        (draft.Tui_input.restored = [])

(* --- undo settle into another tab's draft keeps the record,
       at the offset appendPrompt put it (draft + blank line) --- *)

let () =
  let _current, state = make_state () in
  let session = Session.create_new ~title:"Par566 other undo" () in
  Session.add_user session "elsewhere undo";
  Session.add_assistant session "answer";
  let user = List.hd (Session.history session) in
  let draft =
    {
      (Tui_input.fresh state.Tui_app.input) with
      Tui_input.text = "typed";
      cursor = 5;
    }
  in
  let state =
    {
      (arm state (Session.id session) (Message.id user) false) with
      Tui_app.tab_drafts = [ (Session.id session, draft) ];
    }
  in
  let state = Tui_app.apply_interrupt_revert state session in
  match List.assoc_opt (Session.id session) state.Tui_app.tab_drafts with
  | None -> check "unmounted undo stashes a draft" false
  | Some draft ->
      check "unmounted undo appends after the draft"
        (draft.Tui_input.text = "typed\n\nelsewhere undo");
      check "unmounted undo records the segment at its offset"
        (draft.Tui_input.restored = [ ("elsewhere undo", 7) ])
