(* par334: composer/home/session undo-revert-fork/queue/steer/
   history/stash rescan vs opencode v2.6.6 (routes/session/
   index.tsx session.undo/redo + undoPending, component/prompt/
   index.tsx interrupt take-back, component/prompt/draft-stash.ts
   appendToSessionPrompt; read as text only).

   Fork dialog, queued/pending-steer dialogs, stash pop/list and
   the send-time unreadable-attachment warning already match.
   Gaps fixed:
   - session.undo was a no-op while a turn ran; the original
     interrupts, waits for the settle, then stages the revert
     and appends the restored prompt.
   - session.undo ignored pending prompts; the original undoes
     the last pending (queue/steer) user message by cancelling
     its inbox item and appending it to the composer, staging
     no revert.
   - esc interrupt never took the prompt back; the original
     returns it (revert stage files:false + commit, so no
     reverted notice) when the composer is empty, nothing is
     pending, and the model had not answered with text or a
     tool call yet. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par334: " ^ name)

let make_state () =
  let session = Session.create_new ~title:"Par334" () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  (session, Tui_app.create ~width:120 ~height:36 tui)

let running state =
  { state with Tui_app.live = Tui_live.begin_turn state.Tui_app.live "go" }

let pending session_id id text delivery : Tui_app.pending_prompt =
  {
    pending_session_id = session_id;
    pending_id = id;
    pending_text = text;
    pending_files = [];
    pending_mentions = [];
    pending_delivery = delivery;
    pending_admitted_at = 0L;
  }

let with_draft state text =
  {
    state with
    Tui_app.input =
      {
        state.Tui_app.input with
        Tui_input.text;
        cursor = String.length text;
      };
  }

let cancelled = ref []

let () =
  Tui_app.set_pending_hooks
    ~admit:(fun _ -> ())
    ~update:(fun _session_id pending_id action ->
      cancelled := (pending_id, action) :: !cancelled);

  (* --- undo targets the last pending prompt, cancelling it --- *)
  let session, state = make_state () in
  Session.add_user session "settled prompt";
  Session.add_assistant session "answer";
  let sid = Session.id session in
  let state = running state in
  let state =
    {
      state with
      Tui_app.queued =
        [
          pending sid "msg_q1" "queued one" Tui_app.Queue;
          pending sid "msg_s1" "steer one" Tui_app.Steer;
        ];
    }
  in
  let state = with_draft state "draft" in
  let state, action = Tui_app.dispatch_command state "session.undo" in
  check "pending undo does not interrupt" (action = Tui_app.Continue);
  check "pending undo cancels the last pending"
    (!cancelled = [ ("msg_s1", `Cancel) ]);
  check "pending undo keeps the earlier queued prompt"
    (List.map (fun e -> e.Tui_app.pending_id) state.Tui_app.queued
     = [ "msg_q1" ]);
  check "pending undo appends after the draft"
    (state.Tui_app.input.Tui_input.text = "draft\n\nsteer one");
  check "pending undo stages no revert" (session.Session.revert = None);
  (* again: the queued one goes next *)
  let state, _ = Tui_app.dispatch_command state "session.undo" in
  check "second undo cancels the queued prompt"
    (List.hd !cancelled = ("msg_q1", `Cancel)
     && state.Tui_app.queued = []
     && state.Tui_app.input.Tui_input.text
        = "draft\n\nsteer one\n\nqueued one");

  (* --- an empty-text pending prompt is skipped --- *)
  let session, state = make_state () in
  Session.add_user session "real prompt";
  let real = List.hd (Session.history session) in
  let state =
    {
      state with
      Tui_app.queued =
        [ pending (Session.id session) "msg_blank" "   " Tui_app.Queue ];
    }
  in
  let _state, _ = Tui_app.dispatch_command state "session.undo" in
  check "empty pending skipped for the settled prompt"
    (match session.Session.revert with
     | Some revert -> revert.Session.messageID = Message.id real
     | None -> false);

  (* --- undo while running interrupts, stages at settle --- *)
  let session, state = make_state () in
  Session.add_user session "first";
  Session.add_assistant session "answer";
  Session.add_user session "second prompt";
  let second = List.nth (Session.history session) 2 in
  let state = running state in
  let state, action = Tui_app.dispatch_command state "session.undo" in
  check "running undo interrupts" (action = Tui_app.Interrupt);
  check "running undo stages nothing yet" (session.Session.revert = None);
  check "running undo arms the settle revert"
    (state.Tui_app.interrupt_revert
     = Some (Session.id session, Message.id second, false));
  let state = Tui_app.apply_interrupt_revert state session in
  check "settle stages the revert"
    (match session.Session.revert with
     | Some revert -> revert.Session.messageID = Message.id second
     | None -> false);
  check "settle appends the restored prompt"
    (state.Tui_app.input.Tui_input.text = "second prompt");
  check "settle disarms" (state.Tui_app.interrupt_revert = None);
  (* redo takes the restored prompt back (the settle idled the
     turn; revert.clear rejects a busy session, par338) *)
  let state =
    {
      state with
      Tui_app.live =
        { state.Tui_app.live with Tui_live.phase = Tui_live.Idle };
    }
  in
  let state, _ = Tui_app.dispatch_command state "session.redo" in
  check "redo clears revert and restored prompt"
    (session.Session.revert = None
     && state.Tui_app.input.Tui_input.text = "");

  (* --- interrupt take-back eligibility --- *)
  let session, state = make_state () in
  Session.add_user session "take me back";
  let user = List.hd (Session.history session) in
  check "empty composer, no pending: take-back armed"
    (Tui_app.interrupt_takeback_target state = Some (Message.id user));
  check "a draft keeps the plain interrupt"
    (Tui_app.interrupt_takeback_target (with_draft state "typing") = None);
  let state =
    {
      state with
      Tui_app.queued =
        [ pending (Session.id session) "msg_q" "later" Tui_app.Queue ];
    }
  in
  check "a pending prompt keeps the plain interrupt"
    (Tui_app.interrupt_takeback_target state = None);

  (* --- take-back commits: prompt returns, history drops it --- *)
  let session, state = make_state () in
  Session.add_user session "earlier";
  Session.add_assistant session "answer";
  Session.add_user session "reword me";
  let user = List.nth (Session.history session) 2 in
  (* reasoning only: the model has not answered yet *)
  ignore
    (Session.add_message session
       (Message.assistant ~agent:"build"
          ~model:{ Message.id = "m0"; providerID = "p0"; variant = None }
          [
            Message.Reasoning
              {
                text = "thinking";
                native = None;
                time_created = None;
                time_completed = None;
              };
          ]));
  let state =
    {
      state with
      Tui_app.interrupt_revert =
        Some (Session.id session, Message.id user, true);
    }
  in
  let state = Tui_app.apply_interrupt_revert state session in
  check "take-back truncates the prompt and its turn"
    (List.length (Session.history session) = 2);
  check "take-back leaves no revert notice" (session.Session.revert = None);
  check "take-back returns the prompt to the composer"
    (state.Tui_app.input.Tui_input.text = "reword me");

  (* --- take-back declines once the model answered --- *)
  let session, state = make_state () in
  Session.add_user session "keep me";
  let user = List.hd (Session.history session) in
  Session.add_assistant session "partial answer";
  let state =
    {
      state with
      Tui_app.interrupt_revert =
        Some (Session.id session, Message.id user, true);
    }
  in
  let state = Tui_app.apply_interrupt_revert state session in
  check "answered turn is not taken back"
    (List.length (Session.history session) = 2
     && session.Session.revert = None
     && state.Tui_app.input.Tui_input.text = "");

  (* --- a tool call also counts as answered --- *)
  let session, state = make_state () in
  Session.add_user session "run it";
  let user = List.hd (Session.history session) in
  ignore
    (Session.add_message session
       (Message.assistant ~agent:"build"
          ~model:{ Message.id = "m0"; providerID = "p0"; variant = None }
          [
            Message.Tool
              {
                id = "tool-1";
                name = "bash";
                executed = None;
                native = None;
                state =
                  Message.Running
                    { input = []; metadata = []; data = None };
                time_created = 0L;
                time_ran = None;
                time_completed = None;
              };
          ]));
  let state =
    {
      state with
      Tui_app.interrupt_revert =
        Some (Session.id session, Message.id user, true);
    }
  in
  let state = Tui_app.apply_interrupt_revert state session in
  check "tool call is not taken back"
    (List.length (Session.history session) = 2
     && state.Tui_app.input.Tui_input.text = "");

  (* --- plain-interrupt sentinel settles as a no-op --- *)
  let session, state = make_state () in
  Session.add_user session "stay";
  let state =
    {
      state with
      Tui_app.interrupt_revert = Some (Session.id session, "", true);
    }
  in
  let state = Tui_app.apply_interrupt_revert state session in
  check "sentinel disarms without touching history"
    (state.Tui_app.interrupt_revert = None
     && List.length (Session.history session) = 1
     && state.Tui_app.input.Tui_input.text = "");

  (* --- settle appends to the armed session's draft off-tab --- *)
  let session, _state = make_state () in
  Session.add_user session "off tab prompt";
  let user = List.hd (Session.history session) in
  let other, _other_state = make_state () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false other
  in
  let state =
    {
      (Tui_app.create ~width:120 ~height:36 tui) with
      Tui_app.interrupt_revert =
        Some (Session.id session, Message.id user, false);
    }
  in
  let state = Tui_app.apply_interrupt_revert state session in
  check "off-tab settle stages on the armed session"
    (session.Session.revert <> None);
  check "off-tab settle writes that session's draft"
    (match List.assoc_opt (Session.id session) state.Tui_app.tab_drafts with
     | Some draft -> draft.Tui_input.text = "off tab prompt"
     | None -> false);
  check "off-tab settle leaves the current composer alone"
    (state.Tui_app.input.Tui_input.text = "");

  print_endline "test_par334 ok"
